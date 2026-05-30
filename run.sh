#!/bin/bash

# If the first argument is exactly "-v", shift the arguments over by 1
if [ "$1" == "-v" ]; then
  shift
fi

# Ensure a directory argument is provided
if [ -z "$1" ]; then
  echo "Error: No target directory specified."
  echo "Usage: ./run.sh [-v] /path/to/your/code"
  exit 1
fi

MOUNT_DIR=$(realpath "$1")
REPO_NAME=$(basename "$MOUNT_DIR")

# Fixed host folder that persists Cursor preferences, chat history, and extensions
# across runs. Pre-creating these (as the host user) avoids Docker creating the
# bind-mount sources as root, which previously broke the in-container 'ubuntu' user.
CURSOR_DATA_DIR="${HOME}/.cursor-sandbox"
mkdir -p "$CURSOR_DATA_DIR/config" "$CURSOR_DATA_DIR/dot-cursor"

echo "Granting X11 access to Docker..."
xhost +local:docker > /dev/null 2>&1

echo "Starting Cursor with GPU Passthrough..."
echo "Mounting $MOUNT_DIR to /workspace/$REPO_NAME"
echo "Persisting Cursor config/history to $CURSOR_DATA_DIR"

# need these in order to be able to resize the cursor window once it launches for some reason,
# but i dont really understand why exactly that is.
QT_X11_NO_MITSHM=1
_X11_NO_MITSHM=1

# Run with GPU support. Every setting here is crucial in order to be able to run
# electron apps like cursor inside of docker w/ x11 forwarding working. if you change
# stuff in this command, this container will probably no longer work.
# only arg w/ some leeway is --shm-size, you can adjust that down as needed but
# expect it to slow things down or crash if you go too low (i.e. sluggish/frozen GUI response)
docker run --rm \
  --init \
  --net host \
  --shm-size=4gb \
  --gpus all \
  --device /dev/snd \
  -e QT_X11_NO_MITSHM=$QT_X11_NO_MITSHM \
  -e _X11_NO_MITSHM=$_X11_NO_MITSHM \
  -e DISPLAY=$DISPLAY \
  -e BROWSER=/usr/bin/google-chrome-stable \
  -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
  -v ~/.Xauthority:/home/ubuntu/.Xauthority:rw \
  -v "$CURSOR_DATA_DIR/config":/home/ubuntu/.config/Cursor \
  -v "$CURSOR_DATA_DIR/dot-cursor":/home/ubuntu/.cursor \
  -v "$MOUNT_DIR":/workspace/$REPO_NAME \
  cursor-sandbox:v0 \
  dbus-launch --exit-with-session cursor --no-sandbox --password-store=basic --verbose /workspace/$REPO_NAME

echo "Exited!"
