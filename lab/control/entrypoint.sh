#!/bin/sh
# Schlüsselpaar beim ersten Start erzeugen. Der private Schlüssel bleibt im Control-Container.
set -e
[ -f /root/.ssh/id_ed25519 ] || ssh-keygen -q -t ed25519 -N '' -f /root/.ssh/id_ed25519
cp /root/.ssh/id_ed25519.pub /keys/control.pub
exec sleep infinity
