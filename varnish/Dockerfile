FROM varnish:alpine
USER root
RUN apk upgrade --no-cache
USER varnish
COPY default.vcl /etc/varnish/default.vcl
