# 📚 Setup Guide

Complete guide for deploying the HomeLab DevOps infrastructure.

## Prerequisites

### Hardware Requirements

- **Proxmox Host**: 
  - CPU: 8+ cores (16+ recommended)
  - RAM: 32 GB minimum (64 GB recommended)
  - Storage: 500 GB SSD minimum

- **Monitoring Server** (optional separate host):
  - CPU: 2 cores
  - RAM: 4-8 GB
  - Storage: 50 GB

### Software Requirements

- Proxmox VE 8.x installed
- Ubuntu 24.04 cloud image template
- Ansible 2.16+ on control machine
- Terraform 1.14+ (optional)

## Step 1: Prepare Proxmox

### 1.1 Create Cloud-Init Template

```bash
# Download Ubuntu cloud image
wget https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img

# Create VM for template
qm create 9000 --name ubuntu-cloud-template --memory 2048 --cores 2 --net0 virtio,bridge=vmbr0

# Import disk
qm importdisk 9000 noble-server-cloudimg-amd64.img local-lvm

# Configure VM
qm set 9000 --scsihw virtio-scsi-pci --scsi0 local-lvm:vm-9000-disk-0
qm set 9000 --ide2 local-lvm:cloudinit
qm set 9000 --boot c --bootdisk scsi0
qm set 9000 --serial0 socket --vga serial0
qm set 9000 --agent enabled=1

# Convert to template
qm template 9000
```

### 1.2 Create API Token for Terraform

```bash
# On Proxmox host
pveum user add terraform@pam
pveum aclmod / -user terraform@pam -role Administrator
pveum user token add terraform@pam terraform --privsep 0
# Save the token secret!
```

## Step 2: Configure Ansible

### 2.1 Setup Inventory

```bash
cd ansible
cp inventory/hosts.yml.example inventory/hosts.yml
```

Edit `inventory/hosts.yml` with your IP addresses:

```yaml
all:
  children:
    devops:
      hosts:
        gitlab:
          ansible_host: 192.168.2.110  # Your GitLab IP
        harbor:
          ansible_host: 192.168.2.111  # Your Harbor IP
        vault:
          ansible_host: 192.168.2.112  # Your Vault IP
```

### 2.2 Configure Variables

```bash
cp group_vars/all.yml.example group_vars/all.yml
```

Edit `group_vars/all.yml`:

```yaml
network_gateway: "192.168.2.1"  # Your gateway
network_dns: "192.168.2.1"      # Your DNS
```

### 2.3 Setup Ansible Vault (Recommended)

```bash
# Create vault password file
echo "your-vault-password" > ~/.vault_pass
chmod 600 ~/.vault_pass

# Create encrypted secrets
ansible-vault create group_vars/secrets.yml
```

Add secrets:
```yaml
vault_ssh_password: "your-ssh-password"
vault_proxmox_password: "your-proxmox-password"
vault_harbor_password: "Harbor12345"
```

## Step 3: Deploy Infrastructure

### Option A: Using Ansible Only

```bash
# Test connectivity
ansible all -m ping

# Deploy everything
ansible-playbook site.yml

# Or deploy specific components
ansible-playbook playbooks/01-common.yml
ansible-playbook playbooks/02-kubernetes.yml
ansible-playbook playbooks/03-gitlab.yml
ansible-playbook playbooks/04-harbor.yml
ansible-playbook playbooks/05-vault.yml
```

### Option B: Using Terraform + Ansible

```bash
# Provision VMs with Terraform
cd terraform/proxmox
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values

terraform init
terraform plan
terraform apply

# Configure with Ansible
cd ../../ansible
ansible-playbook site.yml
```

## Step 4: Deploy Monitoring

### 4.1 On Monitoring Host

```bash
cd monitoring
docker-compose up -d
```

### 4.2 Install Node Exporter on All Hosts

```bash
# Run on each VM to monitor
ansible-playbook playbooks/monitoring-agents.yml
```

## Step 5: Post-Installation

### 5.1 Access Services

| Service | URL | Default Credentials |
|---------|-----|---------------------|
| Proxmox | https://your-pve:8006 | root / your-password |
| GitLab | http://gitlab-ip | root / (check initial_root_password) |
| Harbor | http://harbor-ip | admin / Harbor12345 |
| Vault | http://vault-ip:8200 | (token from init) |
| Grafana | http://monitor-ip:3000 | admin / admin |
| ArgoCD | http://k8s-ip:32093 | admin / (get from secret) |

### 5.2 Initialize Vault

```bash
# On Vault server
export VAULT_ADDR='http://127.0.0.1:8200'
vault operator init -key-shares=1 -key-threshold=1

# Save the unseal key and root token!

# Unseal
vault operator unseal <unseal-key>
```

### 5.3 Get ArgoCD Password

```bash
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d
```

### 5.4 Configure GitLab Runner

```bash
# On GitLab server
sudo gitlab-runner register \
  --url http://gitlab.your-domain \
  --registration-token <token-from-gitlab-ui>
```

## Step 6: Verify Installation

### Check All Services

```bash
# Kubernetes
kubectl get nodes
kubectl get pods -A

# GitLab
curl -s http://gitlab-ip/-/health

# Harbor
curl -s http://harbor-ip/api/v2.0/health

# Vault
curl -s http://vault-ip:8200/v1/sys/health

# Prometheus targets
curl -s http://monitor-ip:9090/api/v1/targets | jq '.data.activeTargets[].health'
```

## Troubleshooting

### Common Issues

**VM not getting IP:**
```bash
# Check cloud-init
cat /var/log/cloud-init-output.log
```

**Ansible connection failed:**
```bash
# Test SSH manually
ssh user@ip-address

# Check SSH key
ssh-copy-id user@ip-address
```

**Kubernetes pods pending:**
```bash
kubectl describe pod <pod-name> -n <namespace>
kubectl get events --sort-by=.lastTimestamp
```

**Harbor not starting:**
```bash
cd /opt/harbor
docker-compose logs
docker-compose down && docker-compose up -d
```

### Useful Commands

```bash
# Check Ansible inventory
ansible-inventory --list

# Dry run playbook
ansible-playbook site.yml --check

# Verbose mode
ansible-playbook site.yml -vvv

# Run on specific host
ansible-playbook site.yml --limit gitlab
```

## Next Steps

1. Configure SSL certificates for all services
2. Setup backup strategy (Velero for K8s, GitLab backup)
3. Implement GitOps workflow with ArgoCD
4. Create Grafana dashboards
5. Configure alerting rules
