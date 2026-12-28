#!/bin/sh
# Create the key pair on first start. The private key stays in the control container.
set -e
[ -f /root/.ssh/id_ed25519 ] || ssh-keygen -q -t ed25519 -N '' -f /root/.ssh/id_ed25519
cp /root/.ssh/id_ed25519.pub /keys/control.pub
exec sleep infinity
