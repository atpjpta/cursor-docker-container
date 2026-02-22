# Preamble

This is a docker container that lets you run the cursor app in a docker sandbox.

You can volume mount in the specific repo you want it to be able to see.

# Setup

Create a folder named `docker-build-resources/` in this repository's root. Download the latest cursor debian from https://cursor.com/download and place the debian file in `docker-build-resources/`.

This repo has only been tested so far with the debian `cursor_2.5.17_amd64.deb`.

# Building

```bash
docker build -t cursor-sandbox:v0 .
```

# Running

```bash
chmod +x run.sh
./run.sh -v /path/to/your/repo
```
