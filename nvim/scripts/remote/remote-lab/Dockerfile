
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        openssh-server \
        rsync \
        ca-certificates && \
    rm -rf /var/lib/apt/lists/*

RUN useradd -m -s /bin/bash developer && \
    echo 'developer:remote123' | chpasswd && \
    mkdir -p /run/sshd

RUN printf '\n\
PasswordAuthentication yes\n\
PermitRootLogin no\n\
AllowUsers developer\n\
Subsystem sftp internal-sftp\n\
' >> /etc/ssh/sshd_config

COPY entrypoint.sh /entrypoint.sh

RUN chmod +x /entrypoint.sh

EXPOSE 22

ENTRYPOINT ["/entrypoint.sh"]

