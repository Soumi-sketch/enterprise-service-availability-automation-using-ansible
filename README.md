# Enterprise Service Availability and Failure Detection System

An Ansible-based enterprise infrastructure automation project built on **Red Hat Enterprise Linux 10 and Microsoft Azure**. The system monitors critical infrastructure services, detects service failures, executes predefined recovery procedures, and maintains centralized health reports.

---

## Project Overview

In enterprise environments, service downtime can interrupt business operations, affect users, and cause data or productivity losses.

This project implements an automated service availability and failure detection system to monitor and recover critical infrastructure services.

The system uses Ansible automation, Linux service management, systemd timers, Bash scripting, DNS health checks, and centralized reporting.

### Main objectives

- Automate enterprise Linux service deployment and configuration.
- Monitor Apache, MariaDB, DNS, and SSH availability.
- Detect service failures through automated health checks.
- Execute predefined recovery actions.
- Use a local systemd watchdog to recover SSH when the remote connection is unavailable.
- Generate centralized service health reports.
- Schedule recurring monitoring automatically.
- Demonstrate enterprise Linux administration and infrastructure automation practices.

---

## Architecture

The project uses three RHEL 10 virtual machines hosted on Microsoft Azure.

| Machine | Private IP | Responsibilities |
|---|---|---|
| Ansible Controller | `10.10.1.4` | Ansible automation, DNS, monitoring, recovery orchestration and reports |
| Web Server | `10.10.1.5` | Apache HTTPD and SSH |
| Database Server | `10.10.1.6` | MariaDB and SSH |

All three virtual machines communicate through an Azure Virtual Network.

### Architecture diagram

```text
                 Microsoft Azure
                       |
              Virtual Network
              10.10.0.0/16
                       |
               Server Subnet
              10.10.1.0/24
                       |
        +--------------+--------------+
        |              |              |
        v              v              v
+---------------+ +-----------+ +-----------+
| Ansible       | | Web       | | Database  |
| Controller    | | Server    | | Server    |
|               | |           | |           |
| 10.10.1.4     | |10.10.1.5  | |10.10.1.6  |
|               | |           | |           |
| Ansible       | | Apache    | | MariaDB   |
| BIND DNS      | | SSH       | | SSH       |
| Monitoring    | |           | |           |
| Recovery      | |           | |           |
| Reports       | |           | |           |
+---------------+ +-----------+ +-----------+
        |              ^              ^
        +--------------+--------------+
             SSH / Ansible automation
```

**Architecture note:** DNS and the Ansible controller share the same VM because of Azure for Students resource quotas. This creates a shared failure domain and is documented as a design limitation.

---

## Technologies Used

| Technology | Purpose |
|---|---|
| Red Hat Enterprise Linux 10 | Server operating system |
| Microsoft Azure | Cloud infrastructure |
| Ansible Core | Configuration management and automation |
| YAML | Ansible playbooks and configuration |
| Jinja2 | Dynamic configuration and website templates |
| Apache HTTPD | Web service |
| MariaDB | Database service |
| BIND | DNS server |
| OpenSSH | Secure remote administration |
| Bash | Local SSH watchdog and monitoring wrapper |
| systemd | Service and timer management |
| firewalld | Linux host firewall |
| SELinux | Mandatory access control |
| Git and GitHub | Source-code version control |

---

## Project Directory Structure

```text
enterprise-availability/
|
|-- ansible.cfg
|-- .gitignore
|-- README.md
|
|-- inventory/
|   |-- hosts
|
|-- group_vars/
|
|-- playbooks/
|   |-- deploy_apache.yml
|   |-- deploy_dns.yml
|   |-- deploy_mariadb.yml
|   |-- deploy_ssh_watchdog.yml
|   |-- monitor_all.yml
|   |-- recovery_apache.yml
|   |-- recovery_dns.yml
|   |-- recovery_mariadb.yml
|
|-- roles/
|   |-- apache/
|   |   |-- tasks/main.yml
|   |   |-- handlers/main.yml
|   |   |-- templates/index.html.j2
|   |
|   |-- mariadb/
|   |   |-- tasks/main.yml
|   |   |-- handlers/main.yml
|   |   |-- templates/server.cnf.j2
|   |
|   |-- dns/
|   |   |-- tasks/main.yml
|   |   |-- handlers/main.yml
|   |   |-- templates/named.conf.j2
|   |   |-- templates/enterprise.local.zone.j2
|   |
|   |-- ssh_watchdog/
|       |-- tasks/main.yml
|       |-- handlers/main.yml
|       |-- templates/sshd-watchdog.sh.j2
|       |-- templates/sshd-watchdog.service.j2
|       |-- templates/sshd-watchdog.timer.j2
|
|-- scripts/
|   |-- enterprise-monitor.sh
|   |-- systemd/
|       |-- enterprise-monitor.service
|       |-- enterprise-monitor.timer
|
|-- logs/
|
|-- reports/
```

Runtime logs and generated reports are not committed by default.

---

## Infrastructure Configuration

### Ansible Controller

The controller manages the other servers using SSH and Ansible.

Responsibilities:

- Maintain the Ansible inventory.
- Execute deployment playbooks.
- Perform health checks.
- Trigger service recovery playbooks.
- Host the BIND DNS service.
- Generate centralized reports.
- Execute scheduled monitoring.

### Web Server

The web server hosts Apache HTTPD.

Responsibilities:

- Serve the project website.
- Maintain the SSH management service.
- Respond to HTTP health checks.
- Recover Apache when its health check fails.

### Database Server

The database server hosts MariaDB.

Responsibilities:

- Run the MariaDB database service.
- Allow database access within the configured private subnet.
- Maintain SSH management access.
- Recover MariaDB when its health check fails.

---

## Ansible Configuration

The project uses an Ansible inventory to define the managed servers.

Example inventory:

```ini
[web]
web-server ansible_host=10.10.1.5

[database]
db-server ansible_host=10.10.1.6

[managed:children]
web
database

[all:vars]
ansible_user=azureuser
ansible_ssh_private_key_file=/home/azureuser/.ssh/id_ed25519_ansible
ansible_become=true
ansible_python_interpreter=/usr/bin/python3
```

The private SSH key is stored outside the Git repository.

### Ansible configuration

The `ansible.cfg` file defines:

- Inventory location.
- Role search path.
- Automation log location.
- SSH host-key checking.
- Connection timeout.
- Parallel execution settings.
- Privilege escalation through sudo.

---

## Service Deployment

### 1. Apache HTTPD

The Apache role:

- Installs the Apache package.
- Configures firewalld.
- Deploys the website using a Jinja2 template.
- Enables and starts the Apache service.
- Verifies the HTTP endpoint.

Deployment:

```bash
ansible-playbook playbooks/deploy_apache.yml
```

Verification:

```bash
curl -I http://10.10.1.5
```

Expected result:

```text
HTTP/1.1 200 OK
```

### 2. MariaDB

The MariaDB role:

- Installs MariaDB server.
- Deploys the server configuration.
- Creates the required log directory.
- Configures the database service.
- Restricts TCP port 3306 to the private server subnet through a firewalld rich rule.
- Enables and starts MariaDB.

Deployment:

```bash
ansible-playbook playbooks/deploy_mariadb.yml
```

Verification:

```bash
ansible database -b -m shell -a "systemctl is-active mariadb"
```

### 3. DNS using BIND

The DNS role configures BIND on the Ansible controller.

The project uses the lab DNS zone:

```text
enterprise.local
```

DNS records:

| Hostname | IP address |
|---|---|
| ansible-controller.enterprise.local | 10.10.1.4 |
| web-server.enterprise.local | 10.10.1.5 |
| db-server.enterprise.local | 10.10.1.6 |

Deployment:

```bash
ansible-playbook playbooks/deploy_dns.yml
```

Verification:

```bash
dig @127.0.0.1 web-server.enterprise.local +short
```

Expected output:

```text
10.10.1.5
```

### 4. SSH Watchdog

Ansible cannot reliably recover a remote SSH connection if the SSH daemon itself is stopped.

For this reason, the project uses a local systemd watchdog on all three machines.

Components:

- `sshd-watchdog.sh`: checks SSH service status and attempts to start it if stopped.
- `sshd-watchdog.service`: runs the watchdog script.
- `sshd-watchdog.timer`: schedules periodic watchdog execution.

Deployment:

```bash
ansible-playbook playbooks/deploy_ssh_watchdog.yml
```

Verification:

```bash
ansible managed -b -m shell -a \
"systemctl is-enabled sshd-watchdog.timer; systemctl is-active sshd-watchdog.timer"
```

The controller is also configured with the watchdog.

---

## Failure Detection and Automatic Recovery

The system contains dedicated recovery playbooks for Apache, MariaDB and DNS.

### Apache recovery

```bash
ansible-playbook playbooks/recovery_apache.yml
```

The playbook:

1. Checks the local HTTP endpoint.
2. Detects an unsuccessful health check.
3. Restarts Apache when required.
4. Retries the health check.
5. Records the recovery event.
6. Confirms the final service state.

### MariaDB recovery

```bash
ansible-playbook playbooks/recovery_mariadb.yml
```

The playbook checks MariaDB using:

```bash
mariadb-admin ping --silent
```

If the health check fails, it attempts to restart the database service, retries the check and records the result.

### DNS recovery

```bash
ansible-playbook playbooks/recovery_dns.yml
```

The DNS recovery playbook checks the expected DNS response, restarts BIND when necessary, retries the query and records the result.

### SSH recovery

SSH recovery is performed locally through the systemd watchdog rather than relying on a remote Ansible connection to restart the failed daemon.

---

## Centralized Monitoring

The `monitor_all.yml` playbook checks six service conditions:

| Server | Service | Health check |
|---|---|---|
| Web Server | Apache | HTTP endpoint |
| Web Server | SSH | systemd service status |
| Database Server | MariaDB | `mariadb-admin ping` |
| Database Server | SSH | systemd service status |
| Controller | DNS | DNS query using `dig` |
| Controller | SSH | systemd service status |

Run the monitoring playbook:

```bash
ansible-playbook playbooks/monitor_all.yml
```

The results are written to:

```text
reports/health-report.log
```

Example report:

```text
2026-11-20T22:06:44Z | web-server | APACHE | HEALTHY
2026-11-20T22:06:44Z | web-server | SSH | HEALTHY
2026-11-20T22:06:46Z | db-server | MARIADB | HEALTHY
2026-11-20T22:06:46Z | db-server | SSH | HEALTHY
2026-11-20T22:06:48Z | ansible-controller | DNS | HEALTHY
2026-11-20T22:06:48Z | ansible-controller | SSH | HEALTHY
```

---

## Automated Monitoring Schedule

The project uses a Bash wrapper:

```text
scripts/enterprise-monitor.sh
```

It runs the recovery checks followed by centralized monitoring.

The wrapper is installed on the controller at:

```text
/usr/local/sbin/enterprise-monitor.sh
```

A systemd service and timer execute it automatically.

Configured monitoring interval:

```text
Every 5 minutes
```

Inspect the timer:

```bash
systemctl list-timers enterprise-monitor.timer
```

Inspect the service:

```bash
systemctl status enterprise-monitor.service
```

Inspect execution logs:

```bash
journalctl -u enterprise-monitor.service
```

The monitoring service is configured as a `oneshot` service. It is normal for it to show `inactive (dead)` after a successful execution.

---

## Project Verification

The following implementation checks have been performed:

- Ansible connectivity to both managed servers.
- Privilege escalation through sudo.
- Apache deployment and HTTP response verification.
- MariaDB deployment and health verification.
- BIND deployment and DNS query verification.
- Apache recovery playbook execution.
- MariaDB recovery playbook execution.
- DNS recovery playbook execution.
- SSH watchdog deployment and active timer verification on all three VMs.
- SSH failure/recovery test on the web server.
- Six centralized health checks.
- Scheduled monitoring timer configuration.
- Enterprise project webpage deployment.

The SSH watchdog was verified to restore the web server's SSH service after a deliberate stop test.

---

## Security Considerations

- SSH key authentication is used for Ansible administration.
- Private SSH keys are kept outside the Git repository.
- Ansible uses privilege escalation through sudo.
- firewalld is configured on the Linux servers.
- MariaDB access is restricted to the private subnet.
- BIND queries are limited to the local network.
- SELinux is maintained in enforcing mode.
- Azure NSG rules control network traffic at the virtual network level.

**Important:** NSG rules must be reviewed for their actual source, destination, direction, priority and protocol. Broad Internet-facing Any/Any allow rules are not recommended for production.

---

## Known Limitations

1. The controller and DNS server share a single virtual machine.
2. The DNS zone uses `.local` for laboratory purposes.
3. The recovery actions restart services but do not provide high availability or automatic failover to another server.
4. SSH watchdog recovery is local to each VM and cannot repair failures such as a VM power-off or network outage.
5. The project monitors six defined service conditions; it is not a full enterprise observability platform with metrics, alerting integrations or historical dashboards.
6. MariaDB is configured as an infrastructure service; this project does not implement a complete production application database with backup, replication and disaster recovery.

---

## Future Improvements

- Deploy DNS on a separate highly available server.
- Add Prometheus and Grafana for metrics and dashboards.
- Integrate email or messaging alerts.
- Add automated database backup and restore testing.
- Implement database replication.
- Add service availability history and downtime calculations.
- Use Ansible Vault for sensitive configuration.
- Integrate CI/CD for infrastructure configuration validation.
- Introduce a formal incident and recovery reporting system.

---

## Learning Outcomes

This project demonstrates practical knowledge of:

- Enterprise Linux administration.
- RHEL 10 service management.
- Users, permissions and privilege escalation.
- SSH key-based authentication.
- firewalld and SELinux.
- Apache web-server administration.
- MariaDB server administration.
- BIND DNS configuration.
- Ansible inventories, playbooks, roles, handlers and templates.
- Jinja2 templating.
- Bash automation.
- systemd services and timers.
- Service health checks and automated recovery.
- Azure virtual machines and network security.

---

## Author

**Jishaan Mondal**

GitHub: [@mjishaan59-cell](https://github.com/mjishaan59-cell)

Email: jishaan59@gmail.com

## Project Repository

[Enterprise Service Availability and Failure Detection System](https://github.com/mjishaan59-cell/enterprise-service-availability-automation)

---

## Disclaimer

This project is an academic and practical enterprise Linux automation demonstration. Production deployment requires additional high-availability design, security review, backup strategy, monitoring integrations and disaster recovery planning.
