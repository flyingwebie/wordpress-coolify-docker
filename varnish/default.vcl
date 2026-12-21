vcl 4.1;

backend default {
    .host = "nginx";
    .port = "80";
    .connect_timeout = 5s;
    .first_byte_timeout = 300s;
    .between_bytes_timeout = 60s;
}

acl purge {
    "localhost";
    "127.0.0.1";
    "10.0.0.0"/8;
    "172.16.0.0"/12;
    "192.168.0.0"/16;
}

sub vcl_recv {
    # Healthcheck for Varnish container
    if (req.url == "/varnish-health") {
        return (synth(200, "OK"));
    }

    # Handle PURGE / BAN requests from WordPress (Proxy Cache Purge plugin)
    if (req.method == "PURGE" || req.method == "BAN") {
        if (!client.ip ~ purge) {
            return (synth(405, "Not allowed"));
        }
        if (req.http.X-Purge-Method == "regex") {
            ban("req.http.host == " + req.http.host + " && req.url ~ " + req.url);
            return (synth(200, "Banned"));
        }
        return (purge);
    }

    # Only cache GET and HEAD requests
    if (req.method != "GET" && req.method != "HEAD") {
        return (pass);
    }

    # Normalize Accept-Encoding
    if (req.http.Accept-Encoding) {
        if (req.url ~ "\.(?:jpg|jpeg|png|gif|webp|avif|gz|tgz|bz2|tbz|mp3|ogg|mp4|woff|woff2)$") {
            unset req.http.Accept-Encoding;
        } elsif (req.http.Accept-Encoding ~ "gzip") {
            set req.http.Accept-Encoding = "gzip";
        } else {
            unset req.http.Accept-Encoding;
        }
    }

    # Strip common marketing/tracking query parameters to improve cache hit ratio
    if (req.url ~ "(\?|&)(utm_source|utm_medium|utm_campaign|utm_content|utm_term|fbclid|gclid)=") {
        set req.url = regsuball(req.url, "&(utm_source|utm_medium|utm_campaign|utm_content|utm_term|fbclid|gclid)=([A-z0-9_\-\.%25]+)", "");
        set req.url = regsuball(req.url, "\?(utm_source|utm_medium|utm_campaign|utm_content|utm_term|fbclid|gclid)=([A-z0-9_\-\.%25]+)", "?");
        set req.url = regsub(req.url, "\?&", "?");
        set req.url = regsub(req.url, "\?$", "");
    }

    # Bypass cache for WordPress admin, login, REST API, cron, previews, and WooCommerce
    if (
        req.url ~ "^/wp-(login|admin|cron)" ||
        req.url ~ "^/xmlrpc\.php" ||
        req.url ~ "^/wp-json/" ||
        req.url ~ "preview=true" ||
        req.url ~ "^/(cart|checkout|my-account|wc-api|addons)" ||
        req.url ~ "add-to-cart=" ||
        # Nextend Social Login: the OAuth callback must reach WordPress with its session cookie
        req.url ~ "[?&]loginSocial="
    ) {
        return (pass);
    }

    # Per-site URL bypass rules from the VARNISH_BYPASS_URLS environment variable.
    # Filled in by render-vcl.sh when the container starts; never matches when unset.
    if (req.url ~ "__VARNISH_BYPASS_URLS__") {
        return (pass);
    }

    # Bypass cache if user is logged in or has an active cart/comment session
    if (req.http.Cookie ~ "wordpress_logged_in_|comment_author_|wp-postpass_|woocommerce_items_in_cart|wp_woocommerce_session_|wordpress_no_cache|SESSnsl|wordpress_nsl") {
        return (pass);
    }

    # Per-site cookie bypass rules from the VARNISH_BYPASS_COOKIES environment variable.
    # A visitor carrying one of these cookies skips the cache and keeps all their cookies.
    if (req.http.Cookie ~ "__VARNISH_BYPASS_COOKIES__") {
        return (pass);
    }

    # Bypass cache for Authorization header
    if (req.http.Authorization) {
        return (pass);
    }

    # Strip remaining cookies for anonymous requests so Varnish can cache
    unset req.http.Cookie;

    return (hash);
}

sub vcl_hash {
    hash_data(req.url);
    if (req.http.host) {
        hash_data(req.http.host);
    } else {
        hash_data(server.ip);
    }
    # Separate HTTP and HTTPS cache entries if both are served
    if (req.http.X-Forwarded-Proto) {
        hash_data(req.http.X-Forwarded-Proto);
    }
    return (lookup);
}

sub vcl_backend_response {
    # Respect backend no-cache / private headers
    if (beresp.http.Cache-Control ~ "private|no-cache|no-store") {
        set beresp.uncacheable = true;
        set beresp.ttl = 0s;
        return (deliver);
    }

    # Drop Set-Cookie on cacheable GET/HEAD responses. A request that was passed
    # (bereq.uncacheable) is never stored, so its cookies are handed to the visitor.
    if (!bereq.uncacheable && (bereq.method == "GET" || bereq.method == "HEAD")) {
        if (!(bereq.url ~ "^/wp-(login|admin)" || bereq.url ~ "^/(cart|checkout|my-account)")) {
            unset beresp.http.Set-Cookie;
        }
    }

    # Default TTL if backend didn't set one
    if (beresp.ttl <= 0s) {
        set beresp.ttl = 10m;
    }

    # Serve stale content for up to 6h while refreshing in background
    set beresp.grace = 6h;

    return (deliver);
}

sub vcl_deliver {
    if (obj.hits > 0) {
        set resp.http.X-Cache = "HIT";
        set resp.http.X-Cache-Hits = obj.hits;
    } else {
        set resp.http.X-Cache = "MISS";
    }
    unset resp.http.X-Powered-By;
    unset resp.http.Server;
    unset resp.http.X-Varnish;
    unset resp.http.Via;
    return (deliver);
}
