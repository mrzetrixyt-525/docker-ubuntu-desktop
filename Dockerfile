FROM --platform=linux/amd64 ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8
ENV DISPLAY=:1
ENV VNC_GEOMETRY=1024x768
ENV PORT=6080

# Install desktop, VNC/noVNC, Firefox prerequisites, and CLI utilities
RUN apt-get update -y && apt-get install -y --no-install-recommends \
    ca-certificates \
    gnupg \
    locales \
    xfce4 \
    xfce4-goodies \
    xubuntu-icon-theme \
    tigervnc-standalone-server \
    novnc \
    websockify \
    openssl \
    sudo \
    xterm \
    dbus-x11 \
    x11-utils \
    x11-xserver-utils \
    x11-apps \
    vim \
    net-tools \
    curl \
    wget \
    git \
    tzdata \
    && locale-gen en_US.UTF-8 \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Install non-snap Firefox from Mozilla's official APT repository for Ubuntu 24.04 (noble)
RUN install -d -m 0755 /etc/apt/keyrings \
    && wget -q https://packages.mozilla.org/apt/repo-signing-key.gpg -O- \
       | tee /etc/apt/keyrings/packages.mozilla.org.asc > /dev/null \
    && printf "Types: deb\nURIs: https://packages.mozilla.org/apt\nSuites: noble\nComponents: main\nSigned-By: /etc/apt/keyrings/packages.mozilla.org.asc\n" \
       > /etc/apt/sources.list.d/mozilla.sources \
    && printf "Package: firefox*\nPin: origin packages.mozilla.org\nPin-Priority: 1001\n" \
       > /etc/apt/preferences.d/mozilla \
    && printf 'Unattended-Upgrade::Allowed-Origins:: "LP-PPA-mozillateam:noble";\n' \
       > /etc/apt/apt.conf.d/51unattended-upgrades-firefox \
    && apt-get update -y \
    && apt-get install -y --no-install-recommends firefox \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Configure TigerVNC to launch XFCE4 cleanly
RUN mkdir -p /root/.vnc /etc/vnc && touch /root/.Xauthority \
    && printf '#!/bin/sh\nunset SESSION_MANAGER\nunset DBUS_SESSION_BUS_ADDRESS\nexec startxfce4\n' > /root/.vnc/xstartup \
    && chmod +x /root/.vnc/xstartup

# Start VNC on :1 (5901) and bind noVNC to Railway's $PORT (default 6080)
RUN printf '#!/usr/bin/env bash\nset -euo pipefail\nmkdir -p /etc/vnc\nif [ ! -f /etc/vnc/self.pem ]; then\n  openssl req -new -subj "/C=JP" -x509 -days 365 -nodes -out /etc/vnc/self.pem -keyout /etc/vnc/self.pem >/dev/null 2>&1\nfi\nvncserver :1 -localhost no -SecurityTypes None -geometry "${VNC_GEOMETRY:-1024x768}" --I-KNOW-THIS-IS-INSECURE\nexec websockify --web=/usr/share/novnc/ --cert=/etc/vnc/self.pem "0.0.0.0:${PORT:-6080}" localhost:5901\n' > /usr/local/bin/entrypoint.sh \
    && chmod +x /usr/local/bin/entrypoint.sh

EXPOSE 6080

CMD ["/usr/local/bin/entrypoint.sh"]
