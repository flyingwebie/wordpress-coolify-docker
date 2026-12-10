ARG PHP_VERSION=8.4
FROM wordpress:php${PHP_VERSION}-fpm

# Install phpredis (C extension for Valkey/Redis object caching) and WP-CLI
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends unzip less mariadb-client; \
    pecl install redis; \
    docker-php-ext-enable redis; \
    curl -fsSL https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar -o /usr/local/bin/wp; \
    chmod +x /usr/local/bin/wp; \
    rm -rf /var/lib/apt/lists/* /tmp/pear

# 1. Preinstall public WordPress.org plugins (override via WP_PLUGINS build arg)
ARG WP_PLUGINS="redis-cache varnish-http-purge two-factor limit-login-attempts-reloaded"
RUN set -eux; \
    for plugin in $WP_PLUGINS; do \
      curl -fsSL "https://downloads.wordpress.org/plugin/${plugin}.latest-stable.zip" -o "/tmp/${plugin}.zip"; \
      unzip -q -o "/tmp/${plugin}.zip" -d /usr/src/wordpress/wp-content/plugins/; \
      rm -f "/tmp/${plugin}.zip"; \
    done

# 2. Preinstall private/premium plugins from ./plugins/*.zip (e.g. MetaBox AIO, EtchWP)
COPY plugins/ /tmp/custom-plugins/
RUN set -eux; \
    for zip in /tmp/custom-plugins/*.zip; do \
      [ -e "$zip" ] || continue; \
      unzip -q -o "$zip" -d /usr/src/wordpress/wp-content/plugins/; \
    done; \
    rm -rf /tmp/custom-plugins

# 3. Optional: preinstall private plugins from direct URLs (override via WP_PLUGIN_URLS build arg)
ARG WP_PLUGIN_URLS=""
RUN set -eux; \
    for url in $WP_PLUGIN_URLS; do \
      curl -fsSL "$url" -o /tmp/remote-plugin.zip; \
      unzip -q -o /tmp/remote-plugin.zip -d /usr/src/wordpress/wp-content/plugins/; \
      rm -f /tmp/remote-plugin.zip; \
    done; \
    chown -R www-data:www-data /usr/src/wordpress/wp-content/plugins

COPY php/uploads.ini /usr/local/etc/php/conf.d/uploads.ini
COPY php/opcache.ini /usr/local/etc/php/conf.d/opcache.ini
COPY php/security.ini /usr/local/etc/php/conf.d/security.ini
COPY php/www.conf /usr/local/etc/php-fpm.d/zz-www-tuning.conf
