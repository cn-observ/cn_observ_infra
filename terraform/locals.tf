locals {
  nodes = {
    "${var.name_prefix}-cp" = {
      role        = "server"
      flavor      = var.server_flavor
      volume_size = var.server_volume_size
      private_ip  = cidrhost(var.network_cidr, 11)
    }
    "${var.name_prefix}-worker" = {
      role        = "agent"
      flavor      = var.agent_flavor
      volume_size = var.agent_volume_size
      private_ip  = cidrhost(var.network_cidr, 12)
    }
  }

  node_rules = {
    api             = { protocol = "tcp", port = 6443, description = "Kubernetes API between nodes" }
    flannel         = { protocol = "udp", port = 8472, description = "Flannel VXLAN between nodes" }
    kubelet         = { protocol = "tcp", port = 10250, description = "Kubelet between nodes" }
    node_exporter   = { protocol = "tcp", port = 9100, description = "Node exporter between nodes" }
  }

  bastion_name          = "${var.name_prefix}-bastion"
  bastion_private_ip    = cidrhost(var.network_cidr, 10)
  cloud_init            = "#cloud-config\n${yamlencode({ ssh_authorized_keys = [for key in var.ssh_public_keys : trimspace(key)] })}"
}
