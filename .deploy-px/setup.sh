#!/bin/bash
CONF=/etc/nginx/sites-enabled/default
mkdir -p /var/www/xlb-px/assets
if ! grep -q 'location /xlb_px/' "$CONF"; then
  cp -f "$CONF" "$CONF.bak_xlbpx_$(date +%Y%m%d%H%M%S)"
  python3 -c '
p="/etc/nginx/sites-enabled/default"
s=open(p).read()
block="\tlocation /xlb_px/ {\n\t\talias /var/www/xlb-px/;\n\t\tindex index.html;\n\t}\n"
if "location /xlb_px/" not in s:
    s=s.replace("\tlocation /xlb/ {", block+"\tlocation /xlb/ {",1)
    open(p,"w").write(s)
    print("NGINX_BLOCK_ADDED")
'
  nginx -t && systemctl reload nginx && echo NGINX_RELOADED
else
  echo NGINX_ALREADY_OK
fi
