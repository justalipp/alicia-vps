#!/bin/bash
# Alicia-VPS — env loader + SSH welcome banner (dibaca via /etc/profile.d)

# 1) Variable Railway untuk sesi SSH (opsional, aktif jika EXPORT_ENV=1)
[ -r /etc/alicia-env.sh ] && . /etc/alicia-env.sh
[ -r /etc/alicia-vps.conf ] && . /etc/alicia-vps.conf

# 2) Banner hanya untuk terminal interaktif
[ -t 1 ] || return 0 2>/dev/null || exit 0

C_RESET=$'\e[0m'
C_BOLD=$'\e[1m'
C_P1=$'\e[38;5;219m'
C_P2=$'\e[38;5;213m'
C_P3=$'\e[38;5;207m'
C_P4=$'\e[38;5;171m'
C_P5=$'\e[38;5;135m'
C_CYAN=$'\e[38;5;51m'
C_GREEN=$'\e[38;5;46m'
C_YELLOW=$'\e[38;5;220m'
C_GREY=$'\e[38;5;245m'
C_WHITE=$'\e[38;5;231m'

# Memori: pakai cgroup (batas container) bila tersedia, fallback ke `free`
_mem=""
if [ -r /sys/fs/cgroup/memory.current ]; then
  _cur="$(cat /sys/fs/cgroup/memory.current 2>/dev/null)"
  _max="$(cat /sys/fs/cgroup/memory.max 2>/dev/null)"
  if [[ "$_cur" =~ ^[0-9]+$ ]]; then
    if [[ "$_max" =~ ^[0-9]+$ ]]; then
      _mem="$(awk -v c="$_cur" -v m="$_max" 'BEGIN{printf "%.0f MiB / %.0f MiB (%.0f%%)", c/1048576, m/1048576, c*100/m}')"
    else
      _mem="$(awk -v c="$_cur" 'BEGIN{printf "%.0f MiB", c/1048576}')"
    fi
  fi
fi
[ -n "$_mem" ] || _mem="$(free -h 2>/dev/null | awk '/^Mem:/ {print $3 " / " $2}')"

_os="$(. /etc/os-release 2>/dev/null; echo "${PRETTY_NAME:-Linux}")"
_host="${ALICIA_HOSTNAME:-$(hostname 2>/dev/null)}"
_user="$(whoami 2>/dev/null)"
_uptime="$(uptime -p 2>/dev/null | sed 's/^up //')"
_load="$(cut -d' ' -f1-3 /proc/loadavg 2>/dev/null)"
_disk="$(df -h /root/bots 2>/dev/null | awk 'NR==2 {print $3 " / " $2 " (" $5 ")"}')"
_ip="$(hostname -I 2>/dev/null | awk '{print $1}')"
_time="$(date '+%Y-%m-%d %H:%M %Z' 2>/dev/null)"
_node="$(node -v 2>/dev/null || echo 'n/a')"
_npm="$(npm -v 2>/dev/null || echo 'n/a')"
_pm2="$(pm2 -v 2>/dev/null || echo 'n/a')"

row() { printf "  ${C_P2}%-8s${C_RESET} │ ${C_WHITE}%s${C_RESET}\n" "$1" "$2"; }

printf '\n'
printf '%s\n' "${C_P1}${C_BOLD}   █████╗ ██╗     ██╗ ██████╗██╗ █████╗ ${C_RESET}"
printf '%s\n' "${C_P2}${C_BOLD}  ██╔══██╗██║     ██║██╔════╝██║██╔══██╗${C_RESET}"
printf '%s\n' "${C_P3}${C_BOLD}  ███████║██║     ██║██║     ██║███████║${C_RESET}"
printf '%s\n' "${C_P3}${C_BOLD}  ██╔══██║██║     ██║██║     ██║██╔══██║${C_RESET}"
printf '%s\n' "${C_P4}${C_BOLD}  ██║  ██║███████╗██║╚██████╗██║██║  ██║${C_RESET}"
printf '%s\n' "${C_P5}${C_BOLD}  ╚═╝  ╚═╝╚══════╝╚═╝ ╚═════╝╚═╝╚═╝  ╚═╝${C_RESET}"
printf '\n'
printf '%s\n' "${C_WHITE}${C_BOLD}      Alicia-VPS · Ubuntu SSH · Railway${C_RESET}"
[ -n "${ALICIA_CHANNEL:-}" ] && printf '%s\n' "${C_YELLOW}      ${ALICIA_CHANNEL}${C_RESET}"
printf '\n'
printf '%s\n' "${C_GREY}  ──────────────────────────────────────────────${C_RESET}"
row "User"   "${_user} @ ${_host}"
row "OS"     "${_os}"
row "Waktu"  "${_time}"
row "Uptime" "${_uptime:-baru saja}"
row "Load"   "${_load:-n/a}"
row "Memori" "${_mem:-n/a}"
row "Disk"   "${_disk:-n/a}"
row "IP"     "${_ip:-n/a}"
row "Node"   "${_node}  ·  npm ${_npm}"
row "PM2"    "${_pm2}"
printf '%s\n' "${C_GREY}  ──────────────────────────────────────────────${C_RESET}"
printf "  ${C_GREEN}➜${C_RESET} folder bot : ${C_YELLOW}/root/bots${C_RESET}  ${C_GREY}(ketik: bots)${C_RESET}\n"
printf "  ${C_GREEN}➜${C_RESET} jalankan   : ${C_YELLOW}pm2 start npm --name nama-bot -- start${C_RESET}\n"
printf "  ${C_GREEN}➜${C_RESET} simpan     : ${C_YELLOW}pm2 save${C_RESET}  ${C_GREY}(auto-jalan lagi saat restart)${C_RESET}\n"
printf "  ${C_GREEN}➜${C_RESET} status/log : ${C_YELLOW}st${C_RESET} · ${C_YELLOW}logs${C_RESET}  ${C_GREY}(alias pm2 status / pm2 logs)${C_RESET}\n"
printf '\n'
