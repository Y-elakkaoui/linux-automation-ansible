# Ein "frischer" Debian-Server: nur SSH, sudo und Python. Alles Weitere macht Ansible.
FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends openssh-server sudo python3 python3-apt \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --create-home --shell /bin/bash ansible \
    && echo 'ansible ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/ansible
COPY entrypoint.sh /entrypoint.sh
CMD ["sh", "/entrypoint.sh"]
