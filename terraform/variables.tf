# General

variable "cloud" {
  description = "Name of the cloud in clouds.yaml."
  type        = string
  default     = "engines"
}

variable "name_prefix" {
  description = "Prefix for all resource names."
  type        = string
  default     = "cn-observ"
}

variable "image_name" {
  description = "Name of the OS image for all VMs."
  type        = string
  default     = "Debian Trixie 13 (SWITCHengines)"
}

variable "ssh_public_keys" {
  description = "SSH public keys of all admins."
  type        = list(string)

  validation {
    condition     = length(var.ssh_public_keys) > 0
    error_message = "At least one SSH public key is required."
  }
}

# Network

variable "network_cidr" {
  description = "IPv4 range of the private network."
  type        = string
  default     = "10.10.0.0/24"
}

variable "dns_nameservers" {
  description = "DNS servers handed to the VMs by DHCP."
  type        = list(string)
}

variable "floating_ip_pool" {
  description = "Name of the external network that provides floating IPs and the router gateway."
  type        = string
  default     = "public"
}

# Bastion

variable "bastion_floating_ip" {
  description = "Floating IP reserved for the bastion outside of Terraform."
  type        = string

  validation {
    condition     = can(cidrhost("${var.bastion_floating_ip}/32", 0))
    error_message = "Must be an IPv4 address."
  }
}

variable "bastion_ssh_cidrs" {
  description = "CIDRs allowed to reach SSH on the bastion."
  type        = list(string)
}

variable "bastion_flavor" {
  description = "Flavor of the bastion VM."
  type        = string
  default     = "c1.small"
}

variable "bastion_volume_size" {
  description = "Root disk size of the bastion VM in GB."
  type        = number
  default     = 10
}

# Control plane

variable "server_flavor" {
  description = "Flavor of the control plane VM."
  type        = string
  default     = "m1.medium"
}

variable "server_volume_size" {
  description = "Root disk size of the control plane VM in GB."
  type        = number
  default     = 30
}

# Worker

variable "agent_flavor" {
  description = "Flavor of the worker VM."
  type        = string
  default     = "m1.large"
}

variable "agent_volume_size" {
  description = "Root disk size of the worker VM in GB."
  type        = number
  default     = 60
}
