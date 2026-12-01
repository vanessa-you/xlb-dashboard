#!/bin/bash
CONF=/etc/nginx/sites-enabled/default
mkdir -p /var/www/xlb-px/assets
# 清理之前误放在 sites-enabled 里的备份（会导致 nginx -t duplicate upstream）
rm -f /etc/nginx/sites-enabled/default.bak_xlbpx_*
if ! grep -q 'location /xlb_px/' "$CONF"; then
  cp -f "$CONF" /root/nginx_default.bak_xlbpx_$(date +%Y%m%d%H%M%S)
  python3 -c '
p="/etc/nginx/sites-enabled/default"
s=open(p).read()
block="\tlocation /xlb_px/ {\n\t\talias /var/www/xlb-px/;\n\t\tindex index.html;\n\t}\n"
if "location /xlb_px/" not in s:
    s=s.replace("\tlocation /xlb/ {", block+"\tlocation /xlb/ {",1)
    open(p,"w").write(s)
    print("NGINX_BLOCK_ADDED")
'
fi
nginx -t && systemctl reload nginx && echo NGINX_RELOADED
