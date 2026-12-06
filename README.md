# Alicia-VPS · Ubuntu SSH untuk Railway

Ubuntu 24.04 + OpenSSH + Node.js LTS + PM2 + Python 3, siap dipakai sebagai "VPS mini" untuk menjalankan bot di Railway.

## Fitur

- Login SSH root lewat TCP Proxy (port 22), opsional user tambahan dan SSH key
- Mode **key-only** (`DISABLE_PASSWORD_AUTH=1`) + hardening OpenSSH (batas percobaan login, keepalive)
- Endpoint HTTP `/health` (port 8080) supaya service terlihat normal di Railway
- Node.js LTS, npm, PM2, Python 3 (pip + venv), git, tmux, htop, jq
- **PM2 auto-resurrect**: bot yang di-`pm2 save` jalan lagi otomatis setelah restart/redeploy
- Opsional: variable Railway (mis. `BOT_TOKEN`) diteruskan ke sesi SSH & PM2 (`EXPORT_ENV=1`)
- Banner SSH berwarna dengan info memori (sesuai batas container), disk, load, versi Node/PM2
- Shutdown rapi: PM2 dihentikan dengan benar saat container berhenti

## Variables

| Nama | Wajib | Keterangan |
|------|-------|------------|
| `ROOT_PASSWORD` | **Ya** | Password root SSH (min. 8 karakter). Kosong = di-generate dan dicetak ke log |
| `SERVER_HOSTNAME` | Tidak | Nama server di prompt & banner (default `alicia-vps`) |
| `TZ` | Tidak | Timezone (default `Asia/Jakarta`) |
| `SSH_USERNAME` | Tidak | User tambahan, **jangan** `root` (huruf kecil/angka/`_`/`-`) |
| `SSH_PASSWORD` | Tidak | Password user tambahan |
| `AUTHORIZED_KEYS` | Tidak | Public key SSH untuk root, satu key per baris |
| `DISABLE_PASSWORD_AUTH` | Tidak | `1` = login password dimatikan. Hanya aktif jika `AUTHORIZED_KEYS` terisi |
| `EXPORT_ENV` | Tidak | `1` = variable Railway tersedia di sesi SSH root & PM2 |
| `ALICIA_CHANNEL` | Tidak | Teks/link yang tampil di banner |

> Catatan: variable `HOSTNAME` versi lama diganti `SERVER_HOSTNAME`.

## Deploy & koneksi

1. Deploy repo ini ke Railway (builder Dockerfile sudah diatur di `railway.json`)
2. Isi `ROOT_PASSWORD` di Variables
3. **Volume**: mount satu volume ke `/root/bots` agar file bot dan data PM2 tidak hilang saat redeploy
4. Networking → tambahkan **TCP Proxy** ke port `22`
5. (Opsional) Generate domain untuk melihat `/health`
6. Masuk dari terminal:

```bash
ssh root@<tcp-domain> -p <port>
```

## Menjalankan bot

```bash
cd /root/bots && mkdir nama_bot && cd nama_bot
wget "LINK_ZIP" -O file.zip && unzip file.zip && rm file.zip
npm install
pm2 start npm --name "nama-bot" -- start
pm2 save            # simpan supaya otomatis jalan lagi setelah restart
pm2 logs nama-bot
```

Alias di terminal: `bots` (ke `/root/bots`), `st` (`pm2 status`), `logs` (`pm2 logs`), `alicia` (tampilkan banner lagi).

## Tips keamanan

- TCP Proxy bersifat publik dan akan dicoba brute-force. Pakai password panjang, atau lebih baik `AUTHORIZED_KEYS` + `DISABLE_PASSWORD_AUTH=1`
- Jangan menaruh token bot di repo. Simpan di Variables Railway, lalu aktifkan `EXPORT_ENV=1` jika bot dijalankan lewat SSH
- Variable `ROOT_PASSWORD`, `SSH_PASSWORD`, dan `AUTHORIZED_KEYS` tidak pernah diekspor ke sesi SSH

## Struktur

| File | Fungsi |
|------|--------|
| `Dockerfile` | Image Ubuntu + paket + Node + PM2 |
| `entrypoint.sh` | Setup password/user/key, SSH, health server, PM2 resurrect |
| `sshd_alicia.conf` | Hardening OpenSSH |
| `health-server.js` | Endpoint HTTP `/health` |
| `alicia-welcome.sh` | Banner SSH & loader variable |
| `alicia-bashrc.sh` | Prompt & alias |
| `railway.json` | Konfigurasi build/deploy Railway |
| `railway-template.json` | Definisi template Railway |

## Lisensi

MIT · lihat `LICENSE`
