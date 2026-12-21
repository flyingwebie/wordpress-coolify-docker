#!/bin/sh
# Renders the per-site bypass rules into the VCL, then starts Varnish through the
# image's own entrypoint.
#
#   VARNISH_BYPASS_URLS     regex matched against the request URL (path + query)
#   VARNISH_BYPASS_COOKIES  regex matched against the Cookie header
#
# Matching requests skip the cache and reach WordPress with all their cookies.
# Unset or empty means "no extra rule".
set -eu

TEMPLATE=/etc/varnish/default.vcl
OUT_DIR=/tmp/varnish
OUT="$OUT_DIR/default.vcl"
NEVER='(?!)'

check() {
    name="$1"
    value="$2"
    case "$value" in
        *'"'*)
            echo "render-vcl: $name must not contain a double quote" >&2
            exit 1
            ;;
    esac
    if [ "$(printf '%s' "$value" | wc -l)" -ne 0 ]; then
        echo "render-vcl: $name must be a single line" >&2
        exit 1
    fi
}

urls="${VARNISH_BYPASS_URLS:-}"
cookies="${VARNISH_BYPASS_COOKIES:-}"
check VARNISH_BYPASS_URLS "$urls"
check VARNISH_BYPASS_COOKIES "$cookies"

mkdir -p "$OUT_DIR"

# Plain string replacement (no regex or "&" meaning in the replacement text).
BYPASS_URLS="${urls:-$NEVER}" BYPASS_COOKIES="${cookies:-$NEVER}" awk '
function replace(line, token, value,    i) {
    while ((i = index(line, token)) > 0) {
        line = substr(line, 1, i - 1) value substr(line, i + length(token))
    }
    return line
}
{
    line = replace($0, "__VARNISH_BYPASS_URLS__", ENVIRON["BYPASS_URLS"])
    line = replace(line, "__VARNISH_BYPASS_COOKIES__", ENVIRON["BYPASS_COOKIES"])
    print line
}' "$TEMPLATE" > "$OUT"

# Refuse to start with a VCL that does not compile, and say why.
if ! varnishd -C -f "$OUT" > /dev/null 2> "$OUT_DIR/compile.log"; then
    echo "render-vcl: the VCL does not compile, check VARNISH_BYPASS_URLS / VARNISH_BYPASS_COOKIES" >&2
    cat "$OUT_DIR/compile.log" >&2
    exit 1
fi

[ -n "$urls" ] && echo "render-vcl: extra URL bypass: $urls"
[ -n "$cookies" ] && echo "render-vcl: extra cookie bypass: $cookies"

export VARNISH_VCL_FILE="$OUT"
exec /usr/local/bin/docker-varnish-entrypoint "$@"
