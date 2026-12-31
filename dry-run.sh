#!/usr/bin/env bash
set -u
printf 'BOOS DDNS v1.0.0-dev.1 — Dry Run\n'
uname -sm
if [ -r /etc/os-release ]; then grep -E '^(ID|VERSION_ID)=' /etc/os-release; fi
for cmd in bash python3 curl systemctl; do
  if command -v "$cmd" >/dev/null 2>&1; then printf 'OK %s\n' "$cmd"; else printf 'MISSING %s\n' "$cmd"; fi
done
if [ -d /run/systemd/system ]; then echo 'systemd active'; else echo 'WARN: systemd unavailable'; fi
for p in /etc/boos-ddns /usr/local/bin/boos /usr/local/bin/boos-ddns /etc/systemd/system/boos-ddns.timer; do
  if [ -e "$p" ] || [ -L "$p" ]; then printf 'EXISTING: %s\n' "$p"; fi
done
if command -v systemctl >/dev/null 2>&1; then systemctl list-unit-files --no-pager 2>/dev/null | grep -Ei 'ddns|socat|v2bx|xray|komari' || true; fi
printf 'Dry Run finished: no installation or DNS writes performed.\n'
