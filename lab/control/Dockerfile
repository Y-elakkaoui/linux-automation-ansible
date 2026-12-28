FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends ansible-core openssh-client curl ca-certificates \
    && rm -rf /var/lib/apt/lists/*
COPY ansible /ansible
COPY lab/control/entrypoint.sh /entrypoint.sh
WORKDIR /ansible
ENV ANSIBLE_CONFIG=/ansible/ansible.cfg
CMD ["sh", "/entrypoint.sh"]
