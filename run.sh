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

echo "Granting X11 access to Docker..."
xhost +local:docker > /dev/null 2>&1

echo "Starting Cursor with GPU Passthrough..."
echo "Mounting $MOUNT_DIR to /workspace"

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
  -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
  -v ~/.Xauthority:/home/ubuntu/.Xauthority:rw \
  -v $MOUNT_DIR:/workspace \
  cursor-sandbox:v0 \
  dbus-launch --exit-with-session cursor --no-sandbox --verbose

echo "Exited!"
