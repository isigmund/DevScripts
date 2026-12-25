#!/usr/bin/env bash

# Copyright (c) 2021-2026 community-scripts ORG
# Author: isigmund
# License: MIT | https://github.com/community-scripts/DevScripts/raw/main/LICENSE
# Source: https://github.com/X4Applegate/caddyui

source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
setting_up_container
network_check
update_os

var_caddy_admin_url=$(prompt_input_required "Caddy admin API URL (private address of your Caddy, port 2019):" "http://10.10.10.2:2019" 120 "var_caddy_admin_url")
var_caddy_admin_url="${var_caddy_admin_url%/}"
if [[ ! "$var_caddy_admin_url" =~ ^https?://[^/]+$ ]]; then
  msg_error "Caddy admin API URL must look like http://10.10.10.2:2019 (no path), got: ${var_caddy_admin_url}"
  exit 64
fi
if [[ -z "${var_caddyui_ingest:-}" ]]; then
  prompt_confirm "Enable log ingest from Caddy on port 9019?" "n" 60 && var_caddyui_ingest="yes" || var_caddyui_ingest="no"
fi
ingest_listen=""
if [[ "${var_caddyui_ingest,,}" =~ ^(y|yes)$ ]]; then
  ingest_listen="0.0.0.0:9019"
fi

fetch_and_deploy_gh_release "caddyui" "X4Applegate/caddyui" "prebuild" "latest" "/opt/caddyui" "caddyui_*_linux_$(arch_resolve "amd64" "arm64").tar.gz"

msg_info "Configuring CaddyUI"
mkdir -p /opt/caddyui_data
cat <<EOF >/opt/caddyui_data/caddyui.env
CADDYUI_DB=/opt/caddyui_data/caddyui.db
CADDYUI_LISTEN=0.0.0.0:8080
CADDY_ADMIN_URL=${var_caddy_admin_url}
CADDYUI_INGEST_LISTEN=${ingest_listen}
CADDYUI_SYNC_ON_START=1
EOF
chmod 600 /opt/caddyui_data/caddyui.env
msg_ok "Configured CaddyUI"

msg_info "Creating Service"
cat <<EOF >/etc/systemd/system/caddyui.service
[Unit]
Description=CaddyUI
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/caddyui_data
EnvironmentFile=/opt/caddyui_data/caddyui.env
ExecStart=/opt/caddyui/caddyui
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF
systemctl enable -q --now caddyui
msg_ok "Created Service"

if curl -fs -o /dev/null --max-time 5 "${var_caddy_admin_url}/config/"; then
  msg_ok "Reached Caddy admin API at ${var_caddy_admin_url}"
else
  msg_warn "Caddy admin API at ${var_caddy_admin_url} is not reachable yet; fix it later in CaddyUI under Caddy Fleet"
fi

motd_ssh
customize
cleanup_lxc
