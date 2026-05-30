# Preamble

This is a docker container that lets you run the cursor app in a docker sandbox.

You can volume mount in the specific repo you want it to be able to see.

Your Cursor login, preferences, and per-repo chat history persist across runs (see [Persistence](#persistence) below), so you only have to log in once.

# Setup

Create a folder named `docker-build-resources/` in this repository's root. Download the latest cursor debian from https://cursor.com/download and place the debian file in `docker-build-resources/`.

This repo has only been tested so far with the debian `cursor_3.6.21_amd64.deb`.

# Building

```bash
docker build -t cursor-sandbox:v0 .
```

# Running

```bash
chmod +x run.sh
./run.sh -v /path/to/your/repo
```

The repo is mounted at `/workspace/<repo-basename>` inside the container.

# Persistence

`run.sh` keeps your Cursor state on the host in `~/.cursor-sandbox/` so it survives container restarts:

- `~/.cursor-sandbox/config` is mounted to `/home/ubuntu/.config/Cursor` (login/auth, settings, and per-repo chat history).
- `~/.cursor-sandbox/dot-cursor` is mounted to `/home/ubuntu/.cursor` (extensions, etc.).

Chat history is keyed off the workspace path, so mounting the same repo gives you the same conversation history each time.

A few details that make login actually work inside the sandbox:

- Cursor is launched with `--password-store=basic`. Containers have no OS keyring/D-Bus, so Electron's `safeStorage` can't persist the auth token otherwise. `basic` stores it (obfuscated, not encrypted) in the mounted config dir. This is fine for a local sandbox but not for shared/production machines.
- `BROWSER=/usr/bin/google-chrome-stable` is set so `xdg-open` knows which browser to launch for the login flow.
- The image pre-creates `~/.config` / `~/.cache` as the `ubuntu` user and points Chrome's Crashpad at `/tmp`. Without this, Docker creates `~/.config` as root when bind-mounting, Chrome can't create its profile/crash database, and the login browser window silently fails to open.

To start completely fresh (wipe login, settings, and history), delete the host folder:

```bash
rm -rf ~/.cursor-sandbox
```
