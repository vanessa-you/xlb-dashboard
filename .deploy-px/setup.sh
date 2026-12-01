#!/bin/bash
# 幂等：准备 /var/www/xlb-px/ 目录并为 nginx 配置 /xlb_px/ 静态别名
set -e
ROOT=/var/www/xlb-px
mkdir -p "$ROOT/assets"
chmod -R 755 "$ROOT" || true

CONF=""
for f in /etc/nginx/sites-enabled/default /etc/nginx/conf.d/default.conf; do
  if [ -f "$f" ]; then CONF="$f"; break; fi
done
if [ -z "$CONF" ]; then
  echo "!! 未找到 nginx 默认站点配置"
  exit 1
fi
echo "nginx conf = $CONF"

if grep -q "location /xlb_px/" "$CONF"; then
  echo "nginx: /xlb_px/ 已配置，跳过修改"
else
  BAK="/root/nginx-default.bak.$(date +%s)"
  cp -a "$CONF" "$BAK"
  echo "nginx: 备份 → $BAK"
  {
    head -n -1 "$CONF"
    cat <<'EOF'
    location /xlb_px/ {
        alias /var/www/xlb-px/;
        index index.html;
    }
}
EOF
  } > "$CONF.new"
  mv "$CONF.new" "$CONF"
  echo "nginx: 已插入 location /xlb_px/"
  if ! nginx -t; then
    echo "!! nginx -t 失败，回滚配置"
    cp -a "$BAK" "$CONF"
    nginx -t && systemctl reload nginx || true
    exit 1
  fi
fi

nginx -t
systemctl reload nginx || nginx -s reload || true
echo SETUP_PX_OK
