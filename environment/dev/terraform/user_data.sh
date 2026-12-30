#!/bin/bash
set -euxo pipefail

# Assuming the ec2 instance using Amazon Linux 2023

# Update package cache
sudo yum update -y

# Install Docker
sudo yum install -y docker

# Activate the Docker now and on every boot, so the container restarts after a reboot
sudo systemctl enable --now docker

# Add ec2 to the docker group to run docker commands without sudo
sudo usermod -a -G docker ec2-user

# Run finzi-api from Docker Hub. Only ENVIRONMENT and AWS_REGION are set here: the API reads
# the rest from Parameter Store (/finzi/dev/*) and Secrets Manager (finzi/dev/secrets) with the
# instance's IAM role. No access keys and no secrets in this script.
sudo docker run -d --name finzi-api \
  --restart unless-stopped \
  -e ENVIRONMENT=dev \
  -e AWS_REGION=ap-southeast-1 \
  -p 127.0.0.1:8000:8000 \
  jiyo312/finzi-api:latest

# Caddy ends HTTPS in front of the API: it gets a free Let's Encrypt certificate for the domain
# and renews it by itself. DNS for api.jiyopagtananan.com must already point at this
# instance's Elastic IP (hostinger.tf), or the certificate request fails; Caddy retries.
# It runs on the host network, so it can reach the API on 127.0.0.1:8000, which is not
# open to the internet. The volumes keep the certificate across container restarts.
sudo mkdir -p /etc/caddy
sudo tee /etc/caddy/Caddyfile > /dev/null <<'CADDYFILE'
api.jiyopagtananan.com {
  reverse_proxy 127.0.0.1:8000
}
CADDYFILE

sudo docker run -d --name caddy \
  --restart unless-stopped \
  --network host \
  -v /etc/caddy/Caddyfile:/etc/caddy/Caddyfile:ro \
  -v caddy_data:/data \
  -v caddy_config:/config \
  caddy:2

