#!/usr/bin/env bash
_CS_DEFAULT_URL="https://raw.githubusercontent.com/community-scripts/DevScripts/main"
_cs_boot="${COMMUNITY_SCRIPTS_CORE_DIR:-$(dirname "${BASH_SOURCE[0]}")/../../core}/core/build.func"
source "$_cs_boot" 2>/dev/null || source <(curl -fsSL "${COMMUNITY_SCRIPTS_CORE_URL:-https://raw.githubusercontent.com/community-scripts/core/main}/core/build.func")
# Copyright (c) 2021-2026 community-scripts ORG
# Author: isigmund
# License: MIT | https://github.com/community-scripts/DevScripts/raw/main/LICENSE
# Source: https://github.com/X4Applegate/caddyui

APP="CaddyUI"
var_tags="${var_tags:-proxy;management}"
var_cpu="${var_cpu:-1}"
var_ram="${var_ram:-512}"
var_disk="${var_disk:-4}"
var_os="${var_os:-debian}"
var_version="${var_version:-13}"
#var_arm64="${var_arm64:-no}" # unset = ask the user; set yes/no only when verified
var_unprivileged="${var_unprivileged:-1}"

export var_caddy_admin_url="${var_caddy_admin_url:-}"
export var_caddyui_ingest="${var_caddyui_ingest:-}"

header_info "$APP"
variables
color
catch_errors

if [[ -n "${mode:-}" && "${mode,,}" != "appdefaults" && -z "$var_caddy_admin_url" ]]; then
  msg_error "var_caddy_admin_url is required for unattended installs."
  exit 64
fi
if [[ -n "$var_caddy_admin_url" && ! "$var_caddy_admin_url" =~ ^https?://[^/]+/?$ ]]; then
  msg_error "var_caddy_admin_url must look like http://10.10.10.2:2019 (no path), got: ${var_caddy_admin_url}"
  exit 64
fi

function update_script() {
  header_info
  check_container_storage
  check_container_resources

  if [[ ! -d /opt/caddyui ]]; then
    msg_error "No CaddyUI Installation Found!"
    exit
  fi

  if check_for_gh_release "caddyui" "X4Applegate/caddyui"; then
    msg_info "Stopping CaddyUI"
    systemctl stop caddyui
    msg_ok "Stopped CaddyUI"

    CLEAN_INSTALL=1 fetch_and_deploy_gh_release "caddyui" "X4Applegate/caddyui" "prebuild" "latest" "/opt/caddyui" "caddyui_*_linux_$(arch_resolve "amd64" "arm64").tar.gz"

    msg_info "Starting CaddyUI"
    systemctl start caddyui
    msg_ok "Started CaddyUI"
    msg_ok "Updated successfully!"
  fi
  exit
}

start
build_container
description

msg_ok "Completed Successfully!\n"
echo -e "${CREATING}${GN}${APP} setup has been successfully initialized!${CL}"
echo -e "${INFO}${YW}Access it using the following URL:${CL}"
echo -e "${GATEWAY}${BGN}http://${IP}:8080${CL}"
