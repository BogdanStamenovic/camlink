#!/usr/bin/env bash
# camlink lifecycle for ownbox: setup | update | remove. Run from the checkout.
set -euo pipefail
CONF=~/.config/camlink
case ${1:?setup|update|remove} in
  setup|update)
    command -v nft >/dev/null || { echo "camlink: nft not found (pacman -S nftables)" >&2; exit 1; }
    sudo -n nft list tables >/dev/null 2>&1 || echo "camlink: warning: no passwordless sudo for nft; 'off' will only stop units" >&2
    mkdir -p "$CONF"
    [ -f "$CONF/config" ] || cat > "$CONF/config" <<'C'
# camlink settings (shell syntax)
CAM_IP=192.168.1.117
UNITS="roomsight-analyze.timer roomsight-capture.service camhub-go2rtc.service"
C
    ;;
  remove)
    # Leave the link as it is: removing the tool must not silently reconnect the camera.
    sudo -n nft list table inet camlink >/dev/null 2>&1 && echo "camlink: the link is still OFF (table inet camlink kept)" >&2
    if [ -t 0 ]; then read -r -p "Delete $CONF? [y/N] " a || a=""; [ "$a" = y ] && rm -rf "$CONF"; fi
    ;;
esac
