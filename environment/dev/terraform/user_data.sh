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
# the rest from Parameter Store (/finzi/dev/*) and Secrets Manager (/finzi/dev/secrets) with the
# instance's IAM role. No access keys and no secrets in this script.
sudo docker run -d --name finzi-api \
  --restart unless-stopped \
  -e ENVIRONMENT=dev \
  -e AWS_REGION=ap-southeast-1 \
  -p 8000:8000 \
  jiyo312/finzi-api:latest
