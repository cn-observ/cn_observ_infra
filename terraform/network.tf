data "openstack_networking_network_v2" "public" {
  name = var.floating_ip_pool
}

resource "openstack_networking_network_v2" "private" {
  name = var.name_prefix
}

resource "openstack_networking_subnet_v2" "private" {
  name            = var.name_prefix
  network_id      = openstack_networking_network_v2.private.id
  cidr            = var.network_cidr
  ip_version      = 4
  dns_nameservers = var.dns_nameservers

  allocation_pool {
    start = cidrhost(var.network_cidr, 100)
    end   = cidrhost(var.network_cidr, -2)
  }
}

# Router gateway translates outgoing traffic of all VMs
resource "openstack_networking_router_v2" "private" {
  name                = var.name_prefix
  external_network_id = data.openstack_networking_network_v2.public.id
}

resource "openstack_networking_router_interface_v2" "private" {
  router_id = openstack_networking_router_v2.private.id
  subnet_id = openstack_networking_subnet_v2.private.id
}

# Bastion

resource "openstack_networking_secgroup_v2" "bastion" {
  name        = local.bastion_name
  description = "SSH jump host"
}

resource "openstack_networking_secgroup_rule_v2" "bastion_ssh" {
  for_each = toset(var.bastion_ssh_cidrs)

  security_group_id = openstack_networking_secgroup_v2.bastion.id
  description       = "SSH from admin"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 22
  port_range_max    = 22
  remote_ip_prefix  = each.value
}

resource "openstack_networking_port_v2" "bastion" {
  name               = local.bastion_name
  network_id         = openstack_networking_network_v2.private.id
  security_group_ids = [openstack_networking_secgroup_v2.bastion.id]

  fixed_ip {
    subnet_id  = openstack_networking_subnet_v2.private.id
    ip_address = local.bastion_private_ip
  }
}

# Reserved outside of Terraform; destroy only detaches
resource "openstack_networking_floatingip_associate_v2" "bastion" {
  floating_ip = var.bastion_floating_ip
  port_id     = openstack_networking_port_v2.bastion.id

  depends_on = [openstack_compute_instance_v2.bastion, openstack_networking_router_interface_v2.private]
}

# k3s nodes

resource "openstack_networking_secgroup_v2" "k8s" {
  name        = "${var.name_prefix}-k8s"
  description = "k3s cluster nodes"
}

resource "openstack_networking_secgroup_rule_v2" "ssh_bastion" {
  security_group_id = openstack_networking_secgroup_v2.k8s.id
  description       = "SSH from bastion"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 22
  port_range_max    = 22
  remote_group_id   = openstack_networking_secgroup_v2.bastion.id
}

resource "openstack_networking_secgroup_rule_v2" "api_bastion" {
  security_group_id = openstack_networking_secgroup_v2.k8s.id
  description       = "Kubernetes API from bastion"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 6443
  port_range_max    = 6443
  remote_group_id   = openstack_networking_secgroup_v2.bastion.id
}

# Web UIs are NodePort services
resource "openstack_networking_secgroup_rule_v2" "node_ports_bastion" {
  security_group_id = openstack_networking_secgroup_v2.k8s.id
  description       = "NodePort services from bastion"
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 30000
  port_range_max    = 32767
  remote_group_id   = openstack_networking_secgroup_v2.bastion.id
}

resource "openstack_networking_secgroup_rule_v2" "nodes" {
  for_each = local.node_rules

  security_group_id = openstack_networking_secgroup_v2.k8s.id
  description       = each.value.description
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = each.value.protocol
  port_range_min    = each.value.port
  port_range_max    = each.value.port
  remote_group_id   = openstack_networking_secgroup_v2.k8s.id
}

resource "openstack_networking_port_v2" "node" {
  for_each = local.nodes

  name               = each.key
  network_id         = openstack_networking_network_v2.private.id
  security_group_ids = [openstack_networking_secgroup_v2.k8s.id]

  fixed_ip {
    subnet_id  = openstack_networking_subnet_v2.private.id
    ip_address = each.value.private_ip
  }
}
