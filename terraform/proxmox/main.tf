# Terraform configuration for Proxmox VE
# Infrastructure as Code for VM provisioning

terraform {
  required_version = ">= 1.0.0"

  required_providers {
    proxmox = {
      source  = "telmate/proxmox"
      version = ">= 2.9.0"
    }
  }
}

# =============================================================================
# PROVIDER CONFIGURATION
# =============================================================================

provider "proxmox" {
  pm_api_url          = var.proxmox_api_url
  pm_api_token_id     = var.proxmox_token_id
  pm_api_token_secret = var.proxmox_token_secret
  pm_tls_insecure     = var.proxmox_tls_insecure
  pm_parallel         = 2
  pm_timeout          = 600
}

# =============================================================================
# VARIABLES
# =============================================================================

variable "proxmox_api_url" {
  description = "Proxmox API URL"
  type        = string
}

variable "proxmox_token_id" {
  description = "Proxmox API Token ID"
  type        = string
}

variable "proxmox_token_secret" {
  description = "Proxmox API Token Secret"
  type        = string
  sensitive   = true
}

variable "proxmox_tls_insecure" {
  description = "Skip TLS verification"
  type        = bool
  default     = true
}

variable "proxmox_node" {
  description = "Proxmox node name"
  type        = string
  default     = "pve"
}

variable "template_name" {
  description = "Cloud-init template name"
  type        = string
  default     = "ubuntu-cloud-template"
}

variable "storage_pool" {
  description = "Storage pool for VM disks"
  type        = string
  default     = "local-lvm"
}

variable "network_bridge" {
  description = "Network bridge"
  type        = string
  default     = "vmbr0"
}

variable "network_gateway" {
  description = "Network gateway"
  type        = string
  default     = "192.168.2.1"
}

variable "ssh_keys" {
  description = "SSH public keys for cloud-init"
  type        = string
  default     = ""
}

# =============================================================================
# VM DEFINITIONS
# =============================================================================

variable "vms" {
  description = "Map of VMs to create"
  type = map(object({
    vmid    = number
    cores   = number
    memory  = number
    disk    = string
    ip      = string
  }))
  default = {
    "gitlab" = {
      vmid   = 110
      cores  = 4
      memory = 8192
      disk   = "80G"
      ip     = "192.168.2.110"
    }
    "harbor" = {
      vmid   = 111
      cores  = 2
      memory = 4096
      disk   = "100G"
      ip     = "192.168.2.111"
    }
    "vault" = {
      vmid   = 112
      cores  = 2
      memory = 2048
      disk   = "20G"
      ip     = "192.168.2.112"
    }
    "k8s-master" = {
      vmid   = 1000
      cores  = 4
      memory = 8192
      disk   = "50G"
      ip     = "192.168.2.120"
    }
    "k8s-worker1" = {
      vmid   = 1001
      cores  = 4
      memory = 6144
      disk   = "50G"
      ip     = "192.168.2.121"
    }
    "k8s-worker2" = {
      vmid   = 1002
      cores  = 4
      memory = 6144
      disk   = "50G"
      ip     = "192.168.2.122"
    }
  }
}

# =============================================================================
# VM RESOURCES
# =============================================================================

resource "proxmox_vm_qemu" "vm" {
  for_each = var.vms

  name        = each.key
  vmid        = each.value.vmid
  target_node = var.proxmox_node
  
  clone       = var.template_name
  full_clone  = true
  
  cores       = each.value.cores
  memory      = each.value.memory
  agent       = 1
  
  disk {
    size    = each.value.disk
    storage = var.storage_pool
    type    = "scsi"
  }
  
  network {
    model  = "virtio"
    bridge = var.network_bridge
  }
  
  ipconfig0 = "ip=${each.value.ip}/24,gw=${var.network_gateway}"
  
  sshkeys = var.ssh_keys
  
  lifecycle {
    ignore_changes = [
      network,
      disk,
    ]
  }

  tags = "terraform,devops"
}

# =============================================================================
# OUTPUTS
# =============================================================================

output "vm_ips" {
  description = "IP addresses of created VMs"
  value = {
    for name, vm in proxmox_vm_qemu.vm : name => var.vms[name].ip
  }
}

output "vm_ids" {
  description = "VMIDs of created VMs"
  value = {
    for name, vm in proxmox_vm_qemu.vm : name => vm.vmid
  }
}
