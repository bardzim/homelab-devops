# 🏠 HomeLab DevOps Infrastructure

[![Ansible](https://img.shields.io/badge/Ansible-2.16+-EE0000?logo=ansible)](https://www.ansible.com/)
[![Terraform](https://img.shields.io/badge/Terraform-1.14+-7B42BC?logo=terraform)](https://www.terraform.io/)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-1.31+-326CE5?logo=kubernetes)](https://kubernetes.io/)
[![Proxmox](https://img.shields.io/badge/Proxmox-8.x-E57000?logo=proxmox)](https://www.proxmox.com/)

A complete Infrastructure as Code (IaC) project for deploying a production-like DevOps homelab environment on Proxmox VE.

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                          HomeLab Network                                    │
│                           192.168.x.0/24                                    │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  ┌──────────────┐     ┌──────────────────────────────────────────────────┐ │
│  │   Router     │     │              Proxmox VE Host                      │ │
│  │   Gateway    │     │                                                   │ │
│  │              │     │  ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌─────────┐ │ │
│  └──────────────┘     │  │Ansible  │ │GitLab   │ │Harbor   │ │Vault    │ │ │
│                       │  │Terraform│ │CI/CD    │ │Registry │ │Secrets  │ │ │
│                       │  └─────────┘ └─────────┘ └─────────┘ └─────────┘ │ │
│                       │                                                   │ │
│                       │  ┌─────────────────────────────────────────────┐ │ │
│                       │  │           Kubernetes Cluster                 │ │ │
│                       │  │  ┌────────┐ ┌────────┐ ┌────────┐           │ │ │
│                       │  │  │ Master │ │Worker 1│ │Worker 2│           │ │ │
│                       │  │  └────────┘ └────────┘ └────────┘           │ │ │
│                       │  │  + ArgoCD + Ingress NGINX + Flannel CNI     │ │ │
│                       │  └─────────────────────────────────────────────┘ │ │
│                       └──────────────────────────────────────────────────┘ │
│                                                                             │
│  ┌──────────────────────────────────────────────────────────────────────┐  │
│  │                    Monitoring Stack                                   │  │
│  │  Prometheus │ Grafana │ Loki │ Alertmanager │ Promtail               │  │
│  └──────────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────────┘
```

## 📦 Components

| Component | Version | Description |
|-----------|---------|-------------|
| **Proxmox VE** | 8.x | Hypervisor for VM management |
| **Ansible** | 2.16+ | Configuration management & automation |
| **Terraform** | 1.14+ | Infrastructure provisioning |
| **Kubernetes** | 1.31 | Container orchestration |
| **GitLab CE** | 18.x | Source control & CI/CD |
| **Harbor** | 2.11 | Container registry with vulnerability scanning |
| **HashiCorp Vault** | 1.21 | Secrets management |
| **ArgoCD** | 3.2 | GitOps continuous delivery |
| **Prometheus** | latest | Metrics collection |
| **Grafana** | latest | Visualization & dashboards |
| **Loki** | latest | Log aggregation |

## 🚀 Quick Start

### Prerequisites

- Proxmox VE 8.x host
- Ubuntu 24.04 cloud image template
- Network configured (192.168.x.0/24)
- SSH access to Proxmox host

### 1. Clone Repository

```bash
git clone https://github.com/yourusername/homelab-devops.git
cd homelab-devops
```

### 2. Configure Variables

```bash
# Ansible
cp ansible/inventory/hosts.yml.example ansible/inventory/hosts.yml
cp ansible/group_vars/all.yml.example ansible/group_vars/all.yml
# Edit files with your values

# Terraform
cp terraform/proxmox/terraform.tfvars.example terraform/proxmox/terraform.tfvars
# Edit with your Proxmox API credentials
```

### 3. Deploy Infrastructure

```bash
# Using Ansible
cd ansible
ansible-playbook site.yml

# Or using Terraform first
cd terraform/proxmox
terraform init
terraform apply
```

### 4. Deploy Monitoring

```bash
cd monitoring
docker-compose up -d
```

## 📁 Project Structure

```
homelab-devops/
├── ansible/
│   ├── ansible.cfg
│   ├── site.yml
│   ├── inventory/
│   │   └── hosts.yml.example
│   ├── group_vars/
│   │   ├── all.yml.example
│   │   └── k8s.yml
│   ├── playbooks/
│   │   ├── 00-proxmox-provision.yml
│   │   ├── 01-common.yml
│   │   ├── 02-kubernetes.yml
│   │   ├── 03-gitlab.yml
│   │   ├── 04-harbor.yml
│   │   └── 05-vault.yml
│   └── roles/
│       ├── common/
│       ├── docker/
│       ├── kubernetes/
│       ├── gitlab/
│       ├── harbor/
│       └── vault/
├── terraform/
│   └── proxmox/
│       ├── main.tf
│       ├── variables.tf
│       └── terraform.tfvars.example
├── monitoring/
│   ├── docker-compose.yml
│   ├── prometheus/
│   ├── grafana/
│   ├── loki/
│   └── alertmanager/
├── docs/
│   ├── architecture.md
│   └── setup-guide.md
├── .gitignore
└── LICENSE
```

## 🔧 Configuration

### Ansible Inventory Example

```yaml
all:
  children:
    devops:
      hosts:
        gitlab:
          ansible_host: 192.168.x.110
        harbor:
          ansible_host: 192.168.x.111
        vault:
          ansible_host: 192.168.x.112
    k8s:
      children:
        k8s_master:
          hosts:
            k8s-master:
              ansible_host: 192.168.x.120
        k8s_workers:
          hosts:
            k8s-worker1:
              ansible_host: 192.168.x.121
            k8s-worker2:
              ansible_host: 192.168.x.122
```

### Terraform Variables

```hcl
proxmox_api_url    = "https://your-proxmox:8006/api2/json"
proxmox_token_id   = "terraform@pam!terraform"
proxmox_token_secret = "your-token-secret"
```

## 📊 Monitoring Stack

The monitoring stack includes:

- **Prometheus** - Metrics collection and alerting
- **Grafana** - Visualization and dashboards
- **Loki** - Log aggregation
- **Promtail** - Log shipping agent
- **Alertmanager** - Alert routing and notifications

Access URLs (after deployment):
- Grafana: `http://monitoring-host:3000`
- Prometheus: `http://monitoring-host:9090`
- Alertmanager: `http://monitoring-host:9093`

## ☸️ Kubernetes Add-ons

Pre-configured Kubernetes components:

| Add-on | Purpose |
|--------|---------|
| **Flannel** | CNI networking (10.244.0.0/16) |
| **ArgoCD** | GitOps deployments |
| **Ingress NGINX** | Ingress controller |
| **MetalLB** | Load balancer (optional) |

## 🔐 Security Notes

⚠️ **Before using in production:**

1. Change all default passwords
2. Use Ansible Vault for sensitive data
3. Enable TLS/HTTPS where possible
4. Configure proper firewall rules
5. Use SSH keys instead of passwords
6. Regularly update all components

## 🛠️ Troubleshooting

### Check Ansible connectivity
```bash
ansible all -m ping
```

### Verify Kubernetes cluster
```bash
kubectl get nodes
kubectl get pods -A
```

### Check service status
```bash
# GitLab
sudo gitlab-ctl status

# Harbor
docker-compose ps

# Vault
vault status
```

## 📝 TODO

- [ ] Add Velero for Kubernetes backup
- [ ] Implement Longhorn for distributed storage
- [ ] Add Keycloak for SSO
- [ ] Create Grafana dashboards for all services
- [ ] Add GitHub Actions for CI/CD testing

## 📄 License

MIT License - see [LICENSE](LICENSE) file

## 🤝 Contributing

Contributions are welcome! Please read the contributing guidelines first.

## 📚 References

- [Proxmox VE Documentation](https://pve.proxmox.com/wiki/Main_Page)
- [Ansible Documentation](https://docs.ansible.com/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [GitLab CE Documentation](https://docs.gitlab.com/)
- [Harbor Documentation](https://goharbor.io/docs/)
- [HashiCorp Vault Documentation](https://developer.hashicorp.com/vault/docs)

---

⭐ If you found this project helpful, please give it a star!
