#!/bin/bash
set -euo pipefail

PROJECT_DIR="/opt/enterprise-availability"
ANSIBLE_PLAYBOOK="/usr/bin/ansible-playbook"

cd "$PROJECT_DIR"

echo "===== APACHE RECOVERY CHECK ====="
"$ANSIBLE_PLAYBOOK" playbooks/recovery_apache.yml

echo "===== MARIADB RECOVERY CHECK ====="
"$ANSIBLE_PLAYBOOK" playbooks/recovery_mariadb.yml

echo "===== DNS RECOVERY CHECK ====="
"$ANSIBLE_PLAYBOOK" playbooks/recovery_dns.yml

echo "===== CENTRALIZED HEALTH MONITORING ====="
"$ANSIBLE_PLAYBOOK" playbooks/monitor_all.yml

echo "===== MONITORING CYCLE COMPLETED ====="
