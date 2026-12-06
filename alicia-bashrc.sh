
# ---- Alicia-VPS ----
[ -r /etc/alicia-vps.conf ] && . /etc/alicia-vps.conf
export PS1='\[\e[38;5;213m\]\u\[\e[0m\]@\[\e[38;5;177m\]${ALICIA_HOSTNAME:-alicia-vps}\[\e[0m\]:\[\e[38;5;51m\]\w\[\e[0m\]\$ '
alias ll='ls -alh --color=auto'
alias ls='ls --color=auto'
alias bots='cd /root/bots'
alias st='pm2 status'
alias logs='pm2 logs'
alias alicia='bash /etc/profile.d/alicia-welcome.sh'
