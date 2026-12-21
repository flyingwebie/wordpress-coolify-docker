# High-Performance, Security-Hardened WordPress Stack for Coolify

A production-tuned WordPress stack for **Coolify** using **Cloudflare → Coolify Proxy → Varnish → Nginx → WordPress (PHP 8.4 FPM + phpredis + OPcache/JIT) → Valkey + MariaDB**, protected by **CrowdSec**, plus FileBrowser and Adminer for management.

Deploy this repository directly in **Coolify** as a Docker Compose resource (Coolify builds the custom `Dockerfile` automatically).

## ⚡ Architecture & Caching Layers

```
Cloudflare (Edge WAF/DDoS) → Coolify Proxy (HTTPS) → Varnish (Full-Page Cache) → Nginx (Hardened + Static + Gzip) → WordPress (PHP-FPM + OPcache/JIT + phpredis) → Valkey (Auth Object Cache) & MariaDB 11.4
                                                                                       └─► CrowdSec (Log Analysis & Threat Intel)
```

1. **Varnish** (`varnish:alpine`) — Full-page RAM cache (`varnish/default.vcl`). Bypasses `wp-admin`, logged-in users, `wp-json`, and WooCommerce carts/checkouts; supports `PURGE`/`BAN` invalidation and 6h grace mode. Exposes `X-Cache: HIT/MISS` headers.
2. **Nginx** (`nginx:stable-alpine`) — Fast static asset delivery (`1y` immutable cache), Gzip compression, real-IP restoration behind Cloudflare/Coolify, and security hardening (`nginx/default.conf`).
3. **WordPress** (custom `Dockerfile` based on `wordpress:php8.4-fpm`) — Includes:
   - `phpredis` C extension for fastest Valkey object caching
   - Tuned PHP OPcache + JIT (`php/opcache.ini`), PHP-FPM workers (`php/www.conf`), and PHP security (`php/security.ini`)
   - **WP-CLI** preinstalled for users and AI agents
   - Preinstalled public & private plugins baked into `/usr/src/wordpress/wp-content/plugins/`
4. **Valkey** (`valkey/valkey:8-alpine`) — Password-protected in-memory object cache (`allkeys-lru`, isolated on `backend` internal network).
5. **MariaDB** (`mariadb:11.4`) — Tuned InnoDB buffer pool, log size, and temp tables (isolated on `backend` internal network).
6. **CrowdSec** (`crowdsecurity/crowdsec:latest`) — Monitors Nginx logs with `nginx`, `wordpress`, and `http-cve` collections to detect brute-force attacks and scanners.
7. **FileBrowser** & **Adminer** — Management tools (stop them in production).

---

## 🛡️ Cybersecurity Layers Included

1. **Nginx & PHP Hardening**:
   - Rate-limits `/wp-login.php` (5 req/min per real client IP)
   - Blocks `xmlrpc.php`, sensitive dotfiles, `wp-config.php`, author enumeration (`/?author=1`), and PHP execution inside `/wp-content/uploads/`
   - Security headers (`X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`, `Permissions-Policy`) + hidden server/PHP versions (`server_tokens off`, `expose_php = Off`)
2. **Container & Network Isolation**:
   - `mariadb` and `valkey` live on an `internal: true` `backend` network with zero outbound internet access
   - Valkey requires `$SERVICE_PASSWORD_VALKEY`
   - `no-new-privileges:true` enabled across services
3. **CrowdSec + Cloudflare**:
   - CrowdSec parses Nginx logs (`crowdsec/acquis.yaml`). To auto-ban detected IPs at Cloudflare's edge, you can connect a [CrowdSec Cloudflare Worker Bouncer](https://docs.crowdsec.net/u/bouncers/cloudflare-workers/) to this CrowdSec LAPI.
4. **WordPress Security Plugins**:
   - Preinstalls `two-factor` and `limit-login-attempts-reloaded` alongside caching plugins.

---

## 🔧 Per-Client Rewrite Rules (Replacing `.htaccess` Without Separate Repos)

Since Nginx does not read `.htaccess` and you can deploy this **same repository** for every client in Coolify, set per-client Nginx rules using the `NGINX_CUSTOM_RULES` environment variable in Coolify's UI (no separate repo needed).

On container startup, Nginx writes `NGINX_CUSTOM_RULES` to `/etc/nginx/custom.conf` and includes it inside the `server {}` block.

Because Nginx uses `;` and `{ }` as delimiters, **you can write everything on a single line** in Coolify's Environment Variables UI:

- **Single 301 redirect:**
  ```
  location = /old-page { return 301 /new-page; }
  ```
- **Multiple rules on one line:**
  ```
  location = /old-page { return 301 /new-page; } location = /promo { return 302 /shop; } location ^~ /private-dir { deny all; }
  ```
- **Regex / wildcard redirect (using `$1`):**
  ```
  rewrite ^/blog/(.*)$ /articles/$1 permanent;
  ```
  > **Important in Coolify:** Whenever your rule contains `$` (like `$1`, `$uri`, or `$request_uri`), enable the **"Is Literal?"** checkbox on `NGINX_CUSTOM_RULES` in Coolify so Coolify doesn't try to expand `$1` as an environment variable.

After updating `NGINX_CUSTOM_RULES` in Coolify, restart or redeploy the stack to apply the rules.

---

## 🚦 Per-Client Varnish Cache Bypass (`VARNISH_BYPASS_URLS` / `VARNISH_BYPASS_COOKIES`)

For anonymous visitors Varnish caches every GET request and **removes all cookies** before the request reaches WordPress, except a known list (`wordpress_logged_in_`, WooCommerce session cookies, `wordpress_no_cache`, ...). A plugin that keeps its own cookie for a visitor who is not logged in (a login flow, a custom checkout, a language choice) therefore never sees that cookie.

Two environment variables add per-client rules without editing the VCL:

- `VARNISH_BYPASS_URLS`: a regex matched against the request URL (path and query string).
- `VARNISH_BYPASS_COOKIES`: a regex matched against the `Cookie` header.

A request that matches either one skips the cache, reaches WordPress with all its cookies, and gets its `Set-Cookie` headers back. On startup `varnish/render-vcl.sh` writes both values into the VCL and compiles it: a regex that does not compile, or a value containing `"` or a line break, stops the container with the reason in its log, so check the Varnish logs after a change.

Example (multilingual site with its own login, portal and checkout pages):
```
VARNISH_BYPASS_URLS=^(/[a-z]{2})?/(access|login|customer-portal|checkout|cart|my-account)(/|\?|$)|[?&](order-pay|key)=
VARNISH_BYPASS_COOKIES=my_checkout_cookie|my_lang_cookie
```

> **Important in Coolify:** a regex with `$` needs the **"Is Literal?"** checkbox, as for `NGINX_CUSTOM_RULES`.

Built in, with no variable needed: Nextend Social Login callbacks (`?loginSocial=`) and its session cookie (`SESSnsl`, `wordpress_nsl`) always bypass the cache. Without that, Google and Facebook login fail with "Unable to validate CSRF state".

Redeploy the stack after changing either variable.

---

## 🔌 Preinstalling Public & Private Plugins (MetaBox AIO, EtchWP, etc.)

All preinstalled plugins are extracted into `/usr/src/wordpress/wp-content/plugins/` at Docker build time so every fresh WordPress volume gets them automatically.

### 1. Public WordPress.org plugins (`WP_PLUGINS`)
Set `WP_PLUGINS` in Coolify's environment variables to a space-separated list of WordPress.org slugs:
- Default: `redis-cache varnish-http-purge two-factor limit-login-attempts-reloaded`

### 2. Private / Premium plugins — Per-Client via `WP_PLUGIN_URLS` (Recommended for 1 shared repo)
Set `WP_PLUGIN_URLS` in Coolify's environment variables to a space-separated list of direct `.zip` download URLs (e.g., from a private Cloudflare R2 / S3 bucket or signed URL). Each client deployment can have its own list of premium plugins without committing `.zip` files to Git:
```
WP_PLUGIN_URLS="https://your-private-bucket.example.com/meta-box-aio.zip https://your-private-bucket.example.com/etch.zip"
```

### 3. Private / Premium plugins — Shared across all clients via `plugins/*.zip`
If this repository is **private** and you want the same premium plugins baked into every client site automatically, drop the `.zip` files directly into the [`plugins/`](plugins/) directory (e.g., `plugins/meta-box-aio.zip`, `plugins/etch.zip`). The `Dockerfile` automatically extracts every `plugins/*.zip` during the build.

### Other Build / Runtime Variables
- `PHP_VERSION` — PHP version tag (default: `8.4`; `8.5` can also be tested once all your plugins support it)
- `VARNISH_SIZE` — Varnish RAM allocation (default: `256M`)
- `VARNISH_BYPASS_URLS` / `VARNISH_BYPASS_COOKIES` — extra Varnish cache bypass rules (default: none, see above)
- `VALKEY_MAXMEMORY` — Valkey RAM allocation (default: `256mb`)

### Activate Plugins After WordPress Install
After completing the WordPress install, activate them in **WP Admin → Plugins** or via WP-CLI inside the `wordpress` container:

```bash
wp plugin activate redis-cache varnish-http-purge two-factor limit-login-attempts-reloaded --allow-root
wp redis enable --allow-root
```

---

## ⚠️ IMPORTANT: Stop FileBrowser and Adminer After Build

**Once you have finished building and configuring your website, stop the FileBrowser and Adminer containers in Coolify to increase security.**

## 🔐 Getting FileBrowser Credentials

Retrieve the autogenerated `admin` password from the **FileBrowser container logs in Coolify**.

## 📊 Adminer Database Access

- **System**: MySQL | **Server**: `mariadb` | **Username**: `$SERVICE_USER_WORDPRESS` | **Password**: `$SERVICE_PASSWORD_WORDPRESS` | **Database**: `wordpress`
