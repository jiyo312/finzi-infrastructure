#!/bin/bash
set -euxo pipefail

# Setup docker repository
sudo apt-get update
sudo apt-get install -y ca-certificates curl awscli
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt-get update

# Install Docker
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

JENKINS_ADMIN_PASSWORD=$(aws ssm get-parameter \
  --name /finzi/dev/jenkins/password --with-decryption \
  --query Parameter.Value --output text --region ap-southeast-1)

# Install Jenkins from Dockerhub
sudo docker run -d --name jenkins \
  -e JENKINS_ADMIN_PASSWORD="$JENKINS_ADMIN_PASSWORD" \
  -p 8080:8080 -v jenkins_home:/var/jenkins_home \
  jiyo312/xenkins:2.0