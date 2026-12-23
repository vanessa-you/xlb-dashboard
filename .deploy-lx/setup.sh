#!/bin/bash
# 幂等：准备 /var/www/xlb-lx/ 目录并为 nginx 配置 /hxl_lx/ 静态别名
set -e
ROOT=/var/www/xlb-lx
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

if grep -q "location /hxl_lx/" "$CONF"; then
  echo "nginx: /hxl_lx/ 已配置，跳过修改"
else
  BAK="/root/nginx-default.bak.$(date +%s)"
  cp -a "$CONF" "$BAK"
  echo "nginx: 备份 → $BAK"
  python3 - "$CONF" <<'PY'
import sys
conf = sys.argv[1]
s = open(conf).read().rstrip()
if not s.endswith('}'):
    raise SystemExit('nginx 配置末尾不是 }，终止以免破坏结构')
s = s[:-1].rstrip() + '\n\n    location /hxl_lx/ {\n        alias /var/www/xlb-lx/;\n        index index.html;\n    }\n}\n'
open(conf + '.new', 'w').write(s)
PY
  mv "$CONF.new" "$CONF"
  echo "nginx: 已插入 location /hxl_lx/"
  if ! nginx -t; then
    echo "!! nginx -t 失败，回滚配置"
    cp -a "$BAK" "$CONF"
    nginx -t && systemctl reload nginx || true
    exit 1
  fi
fi

nginx -t
systemctl reload nginx || nginx -s reload || true
echo SETUP_LX_OK
