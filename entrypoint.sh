#!/bin/bash
# Alicia-VPS entrypoint — SSH + HTTP health, jangan sampai crash
set -u

log()  { echo "[Alicia-VPS] $*"; }
warn() { echo "[Alicia-VPS] ! $*"; }

log "boot..."

# ---------- Timezone ----------
if [ -n "${TZ:-}" ] && [ -f "/usr/share/zoneinfo/${TZ}" ]; then
  ln -sf "/usr/share/zoneinfo/${TZ}" /etc/localtime 2>/dev/null || true
  echo "${TZ}" > /etc/timezone 2>/dev/null || true
  log "timezone ${TZ}"
elif [ -n "${TZ:-}" ]; then
  warn "TZ '${TZ}' tidak valid, pakai default"
fi

# ---------- Root password ----------
if [ -z "${ROOT_PASSWORD:-}" ]; then
  ROOT_PASSWORD="$(head -c 48 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 20)"
  echo "=============================================="
  log "ROOT_PASSWORD kosong — di-generate otomatis:"
  log "  ${ROOT_PASSWORD}"
  log "Set ROOT_PASSWORD di Variables supaya tetap."
  echo "=============================================="
elif [ "${#ROOT_PASSWORD}" -lt 8 ]; then
  warn "ROOT_PASSWORD terlalu pendek (<8). TCP Proxy itu publik, pakai password kuat atau AUTHORIZED_KEYS."
fi
printf 'root:%s\n' "${ROOT_PASSWORD}" | chpasswd
log "root password applied"

# ---------- Hostname ----------
NEW_HOST="${SERVER_HOSTNAME:-alicia-vps}"
echo "${NEW_HOST}" > /etc/hostname 2>/dev/null || true
hostname "${NEW_HOST}" 2>/dev/null || true

# ---------- User tambahan (bukan root) ----------
if [ -n "${SSH_USERNAME:-}" ] && [ -n "${SSH_PASSWORD:-}" ]; then
  if [ "${SSH_USERNAME}" = "root" ]; then
    warn "SSH_USERNAME tidak boleh 'root', dilewati"
  elif ! [[ "${SSH_USERNAME}" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; then
    warn "SSH_USERNAME '${SSH_USERNAME}' tidak valid (huruf kecil/angka/_/-), dilewati"
  else
    if ! id "${SSH_USERNAME}" &>/dev/null; then
      useradd -m -s /bin/bash "${SSH_USERNAME}" 2>/dev/null || true
      usermod -aG sudo "${SSH_USERNAME}" 2>/dev/null || true
      echo "${SSH_USERNAME} ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/${SSH_USERNAME}" 2>/dev/null || true
      chmod 440 "/etc/sudoers.d/${SSH_USERNAME}" 2>/dev/null || true
    fi
    printf '%s:%s\n' "${SSH_USERNAME}" "${SSH_PASSWORD}" | chpasswd
    log "user ${SSH_USERNAME} ready"
  fi
fi

# ---------- SSH keys ----------
mkdir -p /root/.ssh
chmod 700 /root/.ssh
if [ -n "${AUTHORIZED_KEYS:-}" ]; then
  printf '%s\n' "${AUTHORIZED_KEYS}" > /root/.ssh/authorized_keys
  chmod 600 /root/.ssh/authorized_keys
  log "authorized_keys applied"
fi

# ---------- Mode auth SSH ----------
AUTH_CONF=/etc/ssh/sshd_config.d/00-alicia-auth.conf
mkdir -p /etc/ssh/sshd_config.d
if [ "${DISABLE_PASSWORD_AUTH:-0}" = "1" ]; then
  if [ -s /root/.ssh/authorized_keys ]; then
    echo "PasswordAuthentication no" > "${AUTH_CONF}"
    log "login password DIMATIKAN (key-only)"
  else
    echo "PasswordAuthentication yes" > "${AUTH_CONF}"
    warn "DISABLE_PASSWORD_AUTH=1 tapi AUTHORIZED_KEYS kosong — password tetap aktif biar tidak terkunci"
  fi
else
  echo "PasswordAuthentication yes" > "${AUTH_CONF}"
fi

mkdir -p /root/bots /run/sshd
ssh-keygen -A 2>/dev/null || true

if ! /usr/sbin/sshd -t 2>/tmp/sshd-test.log; then
  warn "konfigurasi sshd bermasalah: $(cat /tmp/sshd-test.log)"
  rm -f "${AUTH_CONF}"
fi

# ---------- Info non-rahasia untuk banner & prompt ----------
{
  printf 'ALICIA_HOSTNAME=%q\n' "${NEW_HOST}"
  printf 'ALICIA_CHANNEL=%q\n' "${ALICIA_CHANNEL:-}"
  printf 'TZ=%q\n' "${TZ:-}"
} > /etc/alicia-vps.conf
chmod 644 /etc/alicia-vps.conf

# ---------- (Opsional) Variable Railway -> sesi SSH ----------
# sshd tidak mewarisi environment container. EXPORT_ENV=1 menyalin variable
# (kecuali password/keys & variable sistem) ke /etc/alicia-env.sh (hanya root).
rm -f /etc/alicia-env.sh
if [ "${EXPORT_ENV:-0}" = "1" ]; then
  (
    umask 077
    : > /etc/alicia-env.sh
    while IFS= read -r -d '' kv; do
      k="${kv%%=*}"; v="${kv#*=}"
      [[ "$k" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || continue
      case "$k" in
        ROOT_PASSWORD|SSH_PASSWORD|AUTHORIZED_KEYS|PATH|HOME|PWD|OLDPWD|SHLVL|_|HOSTNAME|TERM|LANG|LC_ALL|DEBIAN_FRONTEND|PORT|PM2_HOME|SERVER_HOSTNAME|EXPORT_ENV|DISABLE_PASSWORD_AUTH) continue ;;
      esac
      printf 'export %s=%q\n' "$k" "$v" >> /etc/alicia-env.sh
    done < <(env -0)
  )
  log "variable Railway diekspor ke sesi SSH root"
fi

# ---------- Health HTTP (background, auto-restart) ----------
(
  while true; do
    node /usr/local/bin/health-server.js
    warn "health server berhenti, restart 2 detik"
    sleep 2
  done
) &

# ---------- PM2: jalankan ulang bot yang tersimpan ----------
mkdir -p "${PM2_HOME:-/root/.pm2}"
if [ -f "${PM2_HOME:-/root/.pm2}/dump.pm2" ]; then
  log "pm2 resurrect (bot tersimpan)"
  ( cd /root/bots && pm2 resurrect >/tmp/pm2-resurrect.log 2>&1 || warn "pm2 resurrect gagal, lihat /tmp/pm2-resurrect.log" ) &
fi

# ---------- Shutdown rapi ----------
shutdown() {
  log "menghentikan layanan..."
  pm2 kill >/dev/null 2>&1 || true
  kill $(jobs -p) 2>/dev/null || true
  exit 0
}
trap shutdown TERM INT

# ---------- sshd (auto-restart) ----------
log "starting sshd :22"
while true; do
  /usr/sbin/sshd -D -e &
  wait $!
  warn "sshd berhenti, restart 2 detik"
  sleep 2
done
