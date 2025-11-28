# 🏗️ Architecture Overview

## Network Topology

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         Network: 192.168.x.0/24                             │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  ┌─────────────────┐                                                        │
│  │   Router/DNS    │                                                        │
│  │   192.168.x.1   │                                                        │
│  └────────┬────────┘                                                        │
│           │                                                                 │
│     ┌─────┴─────┬─────────────────────────────────────┐                     │
│     │           │                                     │                     │
│  ┌──┴───┐   ┌───┴───┐                             ┌───┴───┐                 │
│  │ PVE1 │   │ PVE2  │                             │Monitor│                 │
│  │ .200 │   │ .201  │                             │ .134  │                 │
│  └──┬───┘   └───────┘                             └───────┘                 │
│     │                                             Prometheus                │
│     │                                             Grafana                   │
│     │                                             Loki                      │
│     │                                                                       │
│     ├── Ansible   (.101) - Automation                                       │
│     ├── GitLab    (.110) - Git, CI/CD                                       │
│     ├── Harbor    (.111) - Container Registry                               │
│     ├── Vault     (.112) - Secrets Management                               │
│     ├── K8s Master(.120) ─┐                                                 │
│     ├── K8s Worker(.121) ─┼── Kubernetes Cluster                            │
│     └── K8s Worker(.122) ─┘                                                 │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

## Component Interaction

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           CI/CD Pipeline Flow                               │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│   Developer                                                                 │
│      │                                                                      │
│      │ git push                                                             │
│      ▼                                                                      │
│   ┌──────────┐     ┌──────────┐     ┌──────────┐     ┌──────────┐          │
│   │  GitLab  │────►│  GitLab  │────►│  Harbor  │────►│  ArgoCD  │          │
│   │   Repo   │     │    CI    │     │ Registry │     │  GitOps  │          │
│   └──────────┘     └──────────┘     └──────────┘     └────┬─────┘          │
│                          │                                 │                │
│                          │ Secrets                         │ Deploy         │
│                          ▼                                 ▼                │
│                    ┌──────────┐                    ┌──────────────┐         │
│                    │  Vault   │                    │  Kubernetes  │         │
│                    │ Secrets  │                    │   Cluster    │         │
│                    └──────────┘                    └──────────────┘         │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

## Monitoring Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         Monitoring Stack                                    │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│   ┌───────────────────────────────────────────────────────────────────┐    │
│   │                         Grafana                                    │    │
│   │                    (Visualization)                                 │    │
│   └───────────────────────────┬───────────────────────────────────────┘    │
│                               │                                             │
│              ┌────────────────┼────────────────┐                           │
│              │                │                │                           │
│              ▼                ▼                ▼                           │
│   ┌──────────────┐  ┌──────────────┐  ┌──────────────┐                     │
│   │  Prometheus  │  │     Loki     │  │ Alertmanager │                     │
│   │   (Metrics)  │  │    (Logs)    │  │   (Alerts)   │                     │
│   └──────┬───────┘  └──────┬───────┘  └──────────────┘                     │
│          │                 │                                                │
│          │                 │                                                │
│   ┌──────▼───────┐  ┌──────▼───────┐                                       │
│   │Node Exporters│  │   Promtail   │                                       │
│   │  (all hosts) │  │ (log shipper)│                                       │
│   └──────────────┘  └──────────────┘                                       │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

## Resource Allocation

### Proxmox Host Requirements

| Component | CPU | RAM | Disk | Notes |
|-----------|-----|-----|------|-------|
| **Minimum** | 8 cores | 32 GB | 500 GB SSD | Basic setup |
| **Recommended** | 16+ cores | 64 GB | 1 TB NVMe | Full stack |
| **Production** | 32+ cores | 128 GB | 2+ TB NVMe | HA ready |

### VM Resource Allocation

| VM | vCPU | RAM | Disk | Purpose |
|----|------|-----|------|---------|
| Ansible | 2 | 4 GB | 30 GB | Configuration management |
| GitLab | 4 | 8 GB | 80 GB | Source control, CI/CD |
| Harbor | 2 | 4 GB | 100 GB | Container registry |
| Vault | 2 | 2 GB | 20 GB | Secrets management |
| K8s Master | 4 | 8 GB | 50 GB | Control plane |
| K8s Worker x2 | 4 | 6 GB | 50 GB | Workloads |
| **Total** | **22** | **38 GB** | **410 GB** | |

## Network Ports

| Service | Port | Protocol | Description |
|---------|------|----------|-------------|
| Proxmox Web | 8006 | HTTPS | Management UI |
| SSH | 22 | TCP | Remote access |
| GitLab HTTP | 80 | HTTP | Web UI |
| GitLab SSH | 22 | TCP | Git over SSH |
| Harbor | 80/443 | HTTP/S | Registry |
| Vault | 8200 | HTTP | API & UI |
| K8s API | 6443 | HTTPS | Kubernetes API |
| NodePort Range | 30000-32767 | TCP | K8s services |
| Prometheus | 9090 | HTTP | Metrics |
| Grafana | 3000 | HTTP | Dashboards |
| Loki | 3100 | HTTP | Logs API |
| Alertmanager | 9093 | HTTP | Alerts |
| Node Exporter | 9100 | HTTP | Host metrics |
