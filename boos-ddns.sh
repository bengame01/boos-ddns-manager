#!/usr/bin/env bash
set -euo pipefail
core=/opt/boos-ddns-manager/ddns.py
if [ "$#" -gt 0 ]; then exec python3 "$core" "$@"; fi
if [ ! -t 0 ]; then exec python3 "$core" --help; fi
# Interactive startup: one protected DNS check, then show the menu.
printf '\nBOOS DDNS：啟動時自動檢查 DNS...\n'
if ! python3 "$core" update; then
  printf '自動檢查未完成，請查看日誌或稍後重試。\n'
fi
while true; do
  printf '\nBOOS DDNS Manager v1.0.0-dev.1\n'
  printf '%s\n' '1. 新增域名' '2. 查看 DNS 清單' '3. 移除設定（保留 DNS）' '4. Dry Run' '5. 立即更新' '6. Timer 狀態' '7. 更新日誌' '8. 選擇 IPv6 網卡' '0. 離開'
  read -r -p '選項: ' choice || exit 0
  case "$choice" in
    1) read -r -p '域名: ' name
       read -r -p 'Cloudflare Zone ID: ' zone
       read -r -p 'IP 模式 [dual/v4/v6]（預設 dual）: ' mode
       python3 "$core" add "$name" "$zone" --mode "${mode:-dual}" || true;;
    2) python3 "$core" list || true;;
    3) read -r -p '域名: ' name
       read -r -p '類型 [A/AAAA]: ' kind
       python3 "$core" remove "$name" "$kind" || true;;
    4) python3 "$core" dry-run || true;;
    5) python3 "$core" update || true;;
    6) python3 "$core" status || true;;
    7) python3 "$core" logs || true;;
    8) read -r -p '網卡（留空自動）: ' nic
       python3 "$core" ipv6-interface "$nic" || true;;
    0) exit 0;;
    *) echo '請重新輸入';;
  esac
done
