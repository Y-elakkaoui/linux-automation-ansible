#!/bin/sh
set -e
while [ ! -s /keys/control.pub ]; do sleep 1; done
install -d -o ansible -g ansible -m 700 /home/ansible/.ssh
install -o ansible -g ansible -m 600 /keys/control.pub /home/ansible/.ssh/authorized_keys
mkdir -p /run/sshd
ssh-keygen -A
exec /usr/sbin/sshd -D -e
