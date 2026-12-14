#!/bin/bash
# Runs on the temporary Packer build instance as root.
set -euxo pipefail

# OS updates and the container runtime
dnf -y update
dnf -y install podman unzip

# AWS CLI v2 (used only by ecr-login)
curl -sSfL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip
unzip -q /tmp/awscliv2.zip -d /tmp
/tmp/aws/install
/usr/local/bin/aws --version

# CloudWatch agent (logs + memory/disk metrics). Configured here, started at
# boot by user data, so the build instance itself sends nothing.
dnf -y install https://amazoncloudwatch-agent.s3.amazonaws.com/redhat/amd64/latest/amazon-cloudwatch-agent.rpm
install -o root -g root -m 0644 /tmp/cloudwatch-agent.json \
  /opt/aws/amazon-cloudwatch-agent/etc/hardened-platform.json

# ECR login helper, called by the Quadlet unit before every start
install -o root -g root -m 0755 /tmp/ecr-login /usr/local/bin/ecr-login

# Where user data writes the Quadlet unit and instance details
mkdir -p /etc/containers/systemd /etc/webapp

# Record what this image contains
cat > /etc/webapp/image-info <<INFO
built=$(date -u +%Y-%m-%dT%H:%M:%SZ)
podman=$(podman --version)
INFO

rm -rf /tmp/aws /tmp/awscliv2.zip /tmp/ecr-login /tmp/cloudwatch-agent.json
# Final cleanup happens at the end of harden-and-scan.sh
