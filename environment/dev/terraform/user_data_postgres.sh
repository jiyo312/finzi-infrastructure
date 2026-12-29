#!/bin/bash
set -euxo pipefail

# Assuming the ec2 instance using Amazon Linux 2023
# Runs once, on first boot. Starts Postgres in Docker with its data on a separate EBS volume.

REGION=ap-southeast-1
ENVIRONMENT=dev
DATA_DIR=/var/lib/postgres-data

# Retry a command: IAM permissions can take a few seconds to apply right after boot
retry() {
  for _ in $(seq 1 10); do
    "$@" && return 0
    sleep 6
  done
  return 1
}

# Update package cache
sudo yum update -y

# Install Docker
sudo yum install -y docker

# Activate the Docker now and on every boot, so the container restarts after a reboot
sudo systemctl enable --now docker

# Add ec2 to the docker group to run docker commands without sudo
sudo usermod -a -G docker ec2-user

# The volume is attached by Terraform after the instance starts, so wait for it. It shows up
# as /dev/sdf, /dev/xvdf or /dev/nvme1n1 depending on the instance type.
DEVICE=""
for _ in $(seq 1 60); do
  for candidate in /dev/sdf /dev/xvdf /dev/nvme1n1; do
    if [ -b "$candidate" ]; then
      DEVICE="$candidate"
      break 2
    fi
  done
  sleep 5
done
if [ -z "$DEVICE" ]; then
  echo "Data volume was not attached" >&2
  exit 1
fi

# Format only a new, empty volume, so an existing database is never wiped
if ! blkid "$DEVICE"; then
  mkfs.xfs "$DEVICE"
fi

mkdir -p "$DATA_DIR"
echo "UUID=$(blkid -s UUID -o value "$DEVICE") $DATA_DIR xfs defaults,nofail 0 2" >> /etc/fstab
mount -a

# Settings come from AWS, with the instance's IAM role
POSTGRES_USER=$(retry aws ssm get-parameter --name "/finzi/$ENVIRONMENT/POSTGRES_USER" \
  --query Parameter.Value --output text --region "$REGION")
POSTGRES_DB=$(retry aws ssm get-parameter --name "/finzi/$ENVIRONMENT/POSTGRES_DB" \
  --query Parameter.Value --output text --region "$REGION")

# Keep the password out of the log: no command tracing while it is handled, and it goes to a
# file only root can read instead of the command line
get_password() {
  aws secretsmanager get-secret-value --secret-id "finzi/$ENVIRONMENT/secrets" \
    --region "$REGION" --query SecretString --output text \
    | python3 -c 'import sys, json; print(json.load(sys.stdin)["POSTGRES_PASSWORD"])'
}
set +x
install -m 600 /dev/null /root/postgres.env
printf 'POSTGRES_PASSWORD=%s\n' "$(retry get_password)" > /root/postgres.env
set -x

# PGDATA is a folder inside the volume, because the volume root is not empty after mounting
docker run -d --name postgres \
  --restart unless-stopped \
  --env-file /root/postgres.env \
  -e POSTGRES_USER="$POSTGRES_USER" \
  -e POSTGRES_DB="$POSTGRES_DB" \
  -e PGDATA=/var/lib/postgresql/data/pgdata \
  -v "$DATA_DIR":/var/lib/postgresql/data \
  -p 5432:5432 \
  postgres:17
