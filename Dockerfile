# ============================================================
# Alicia-VPS — Ubuntu SSH untuk Railway
# Ubuntu 24.04 + OpenSSH + Node LTS + PM2 + Python 3 + HTTP health
# ============================================================

FROM ubuntu:24.04

LABEL org.opencontainers.image.title="Alicia-VPS" \
      org.opencontainers.image.description="Ubuntu 24.04 SSH + Node LTS + PM2 for Railway" \
      org.opencontainers.image.licenses="MIT"

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=en_US.UTF-8 \
    LC_ALL=en_US.UTF-8 \
    TERM=xterm-256color \
    TZ=Asia/Jakarta \
    PORT=8080 \
    PM2_HOME=/root/bots/.pm2

RUN userdel -r ubuntu 2>/dev/null || true

RUN sed -i 's/^Components: .*/Components: main restricted universe multiverse/' /etc/apt/sources.list.d/ubuntu.sources 2>/dev/null || true \
    && printf 'Acquire::Retries "5";\nAcquire::http::Timeout "30";\nAcquire::https::Timeout "30";\n' > /etc/apt/apt.conf.d/80-retries

RUN set -eux; \
    for i in 1 2 3; do apt-get update -y && break || sleep 4; done; \
    apt-get install -y --no-install-recommends \
      ca-certificates curl wget gnupg locales tzdata \
      openssh-server sudo \
      git vim nano unzip zip jq \
      net-tools iputils-ping dnsutils \
      htop tmux \
      python3 python3-pip python3-venv \
    || apt-get install -y --no-install-recommends \
      ca-certificates curl wget gnupg locales tzdata \
      openssh-server sudo git vim nano unzip net-tools iputils-ping; \
    apt-get install -y --no-install-recommends neofetch || true; \
    apt-get clean; rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

RUN mkdir -p /run/sshd /root/.ssh /root/bots \
    && chmod 755 /run/sshd && chmod 700 /root/.ssh \
    && ssh-keygen -A \
    && locale-gen en_US.UTF-8

# Hardening SSH (drop-in) + validasi saat build
COPY sshd_alicia.conf /etc/ssh/sshd_config.d/10-alicia.conf
RUN /usr/sbin/sshd -t

RUN set -eux; \
    curl -fsSL https://deb.nodesource.com/setup_lts.x | bash -; \
    apt-get install -y --no-install-recommends nodejs; \
    npm install -g npm@latest pm2; \
    apt-get clean; rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*; \
    node -v && npm -v && pm2 -v

# Health HTTP (Railway melihat service web normal), banner, entrypoint
COPY health-server.js /usr/local/bin/health-server.js
COPY alicia-welcome.sh /etc/profile.d/alicia-welcome.sh
COPY alicia-bashrc.sh /tmp/alicia-bashrc.sh
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /etc/profile.d/alicia-welcome.sh /usr/local/bin/entrypoint.sh \
    && touch /root/.bashrc \
    && cat /tmp/alicia-bashrc.sh >> /root/.bashrc \
    && cat /tmp/alicia-bashrc.sh >> /etc/skel/.bashrc \
    && rm /tmp/alicia-bashrc.sh

WORKDIR /root/bots
EXPOSE 22 8080
CMD ["/usr/local/bin/entrypoint.sh"]
