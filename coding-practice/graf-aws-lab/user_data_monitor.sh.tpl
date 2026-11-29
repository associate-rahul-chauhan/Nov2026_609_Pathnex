#!/bin/bash
# -----------------------------------------------------------------------------
# Monitor host bootstrap (EC2 user-data, runs once as root on first boot).
#
# What this script does:
#   1. Defines a retry helper, because right after boot the network/NAT may not be ready.
#   2. Installs Docker Engine and the Docker Compose plugin from Docker's official apt repo.
#   3. Writes docker-compose.yml, prometheus.yml and a .env file into /opt/monitoring.
#   4. Starts Prometheus (port 9090) and Grafana (port 3000) with docker compose.
#
# Terraform fills in the placeholders (docker_compose_yml, prometheus_yml,
# grafana_admin_user, grafana_admin_pass) before this script reaches the instance.
# Log of this run on the instance: /var/log/cloud-init-output.log
# -----------------------------------------------------------------------------

# Stop on any error (-e), unset variable (-u), failed pipe (pipefail); print each command (-x).
set -euxo pipefail
# Stop apt from asking questions, since nobody is there to answer.
export DEBIAN_FRONTEND=noninteractive

# Run the given command, retrying up to 10 times with 10 seconds between attempts.
retry() {
  local attempts=10
  local sleep_seconds=10
  local n=1

  # "$@" runs the command that was passed to retry, exactly as typed.
  until "$@"; do
    if [ "$n" -ge "$attempts" ]; then
      echo "Command failed after $attempts attempts: $*" >&2
      return 1
    fi
    echo "Attempt $n/$attempts failed, sleeping $sleep_seconds s: $*" >&2
    n=$((n + 1))
    sleep "$sleep_seconds"
  done
}

# --- Install Docker ----------------------------------------------------------

# Refresh package lists and install tools needed to add Docker's apt repository.
retry apt-get update
retry apt-get install -y ca-certificates curl gnupg lsb-release

# Download Docker's signing key so apt can verify Docker packages.
install -m 0755 -d /etc/apt/keyrings
retry curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc

# Add Docker's apt repository for this CPU architecture and Ubuntu release.
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
  > /etc/apt/sources.list.d/docker.list

# Install Docker Engine and the "docker compose" plugin.
retry apt-get update
retry apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Start Docker now and on every reboot.
systemctl enable --now docker

# --- Write monitoring config -------------------------------------------------

mkdir -p /opt/monitoring/prometheus

# Compose file: defines the Prometheus and Grafana containers.
cat > /opt/monitoring/docker-compose.yml <<'COMPOSE'
${docker_compose_yml}
COMPOSE

# Prometheus config: which targets to scrape (includes the target VM's private IP).
cat > /opt/monitoring/prometheus/prometheus.yml <<'PROMCFG'
${prometheus_yml}
PROMCFG

# .env file: docker compose reads it automatically to fill the Grafana login.
# Tracing is turned off here so the password does not appear in the logs.
set +x
cat > /opt/monitoring/.env <<'ENVFILE'
GF_SECURITY_ADMIN_USER=${grafana_admin_user}
GF_SECURITY_ADMIN_PASSWORD=${grafana_admin_pass}
ENVFILE
# Only root can read the file, because it holds the password.
chmod 600 /opt/monitoring/.env
set -x

# --- Start the stack ---------------------------------------------------------

cd /opt/monitoring
# Download the images, then start the containers in the background.
retry docker compose pull
retry docker compose up -d
