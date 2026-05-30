# Start from Ubuntu 24.04
FROM ubuntu:24.04

# Prevent prompts
ENV DEBIAN_FRONTEND=noninteractive

# Update apt and install minimal download tools
RUN apt-get update && apt-get install -y \
    wget \
    sudo \
    git \
    curl \
    ca-certificates \
    gnupg \
    --no-install-recommends \
    && rm -rf /var/lib/apt/lists/*

# Copy your Cursor .deb
COPY docker-build-resources/*.deb /tmp/cursor.deb

# Download Google Chrome .deb. Chrome is necessary to be able to authenticate yourself
# when the cursor IDE prompts you to log-in.
RUN wget -q https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb -O /tmp/chrome.deb

# Install Chrome and Cursor
# Note: Installing Chrome automatically pulls in the graphics/sound dependencies Cursor needs!
RUN apt-get update && apt-get install -y \
    /tmp/chrome.deb \
    /tmp/cursor.deb \
    libcanberra-gtk-module \
    libcanberra-gtk3-module \
    dbus-x11 \
    libxrender1 \
    libxtst6 \
    libxi6 \
    libxrandr2 \
    && rm -rf /var/lib/apt/lists/* \
    && rm /tmp/cursor.deb /tmp/chrome.deb

# Fix DBus machine ID (prevents crashes)
RUN dbus-uuidgen > /var/lib/dbus/machine-id

# Grant passwordless sudo to the built-in 'ubuntu' user
RUN echo "ubuntu ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/ubuntu \
    && chmod 0440 /etc/sudoers.d/ubuntu

# Patch the Chrome wrapper script to always append --no-sandbox. If you just try to run chrome
# without this, the built-in chrome sandbox settings will conflict w/ how docker sandboxes
# things and it will crash as soon as it opens.
# Also point Crashpad at a writable /tmp dir: recent Chrome requires a valid crash-dump
# database, and without one the bundled crashpad handler aborts ('--database is required')
# and takes Chrome down with it before the login window can appear.
RUN sed -i 's|exec -a "$0" "$HERE/chrome" "$@"|exec -a "$0" "$HERE/chrome" "$@" --no-sandbox --crash-dumps-dir=/tmp/chrome-crash|' /opt/google/chrome/google-chrome

# Docker auto-creates the parent of a bind-mount target (~/.config/Cursor, mounted in run.sh)
# as root, which leaves ~/.config unwritable for the 'ubuntu' user. Cursor is unaffected
# because it only writes inside the mounted Cursor/ subdir, but Google Chrome cannot create
# its profile (~/.config/google-chrome), so the login browser silently fails to launch.
# Pre-creating these as 'ubuntu' means Docker finds them already present and leaves them alone.
RUN mkdir -p /home/ubuntu/.config /home/ubuntu/.cache \
    && chown -R ubuntu:ubuntu /home/ubuntu/.config /home/ubuntu/.cache

# Set Chrome as the default browser for xdg-open
RUN update-alternatives --set x-www-browser /usr/bin/google-chrome-stable

# Switch to user
USER ubuntu
WORKDIR /workspace
ENV DISPLAY=:0

# Launch Cursor
CMD ["cursor", "--no-sandbox"]
