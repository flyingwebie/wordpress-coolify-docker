FROM varnish:alpine
USER root
RUN apk upgrade --no-cache
USER varnish
COPY default.vcl /etc/varnish/default.vcl
COPY --chmod=755 render-vcl.sh /usr/local/bin/render-vcl.sh
ENTRYPOINT ["/usr/local/bin/render-vcl.sh"]
