#!/bin/sh
set -eu
mkdir -p /tmp/lists /etc/app/feed
for f in /etc/app/seeds/*.yaml; do
  b=$(basename "$f")
  [ -f "/tmp/lists/$b" ] || cp "$f" "/tmp/lists/$b"
done
: "${HARBOR_UUID:?missing}"
: "${HARBOR_FEED_TOKEN:?missing}"
DOMAIN="${HARBOR_DOMAIN:-${RENDER_EXTERNAL_HOSTNAME:-localhost}}"
sed "s|<YOUR_UUID>|$HARBOR_UUID|g" /etc/app/core.yaml > /tmp/core.yaml
sed "s|<YOUR_FEED_TOKEN>|$HARBOR_FEED_TOKEN|g" /etc/app/edge.conf > /tmp/edge.conf
tmp=$(mktemp)
while IFS= read -r cc; do
  cc=$(printf '%s' "$cc" | tr -d '\r')
  [ -n "$cc" ] || continue
  lc=$(printf '%s' "$cc" | tr 'A-Z' 'a-z')
  printf 'vless://%s@%s:443?encryption=none&security=tls&sni=%s&fp=chrome&type=ws&host=%s&path=%%2Fch%%2F%s#%s-Home\n' \
    "$HARBOR_UUID" "$DOMAIN" "$DOMAIN" "$DOMAIN" "$lc" "$cc" >> "$tmp"
done < /etc/app/seeds/countries.txt
base64 "$tmp" | tr -d '\n' > /etc/app/feed/list.txt
rm -f "$tmp"
/usr/local/bin/core -d /tmp -f /tmp/core.yaml &
/usr/local/bin/refresh &
exec /usr/local/bin/edge run --config /tmp/edge.conf --adapter caddyfile
