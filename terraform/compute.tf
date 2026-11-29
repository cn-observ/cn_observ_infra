data "openstack_images_image_v2" "os" {
  name        = var.image_name
  most_recent = true
}

resource "openstack_compute_instance_v2" "bastion" {
  name        = local.bastion_name
  flavor_name = var.bastion_flavor
  user_data   = local.cloud_init

  block_device {
    uuid                  = data.openstack_images_image_v2.os.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.bastion_volume_size
    boot_index            = 0
    delete_on_termination = true
  }

  network {
    port = openstack_networking_port_v2.bastion.id
  }

  # A newer image or another SSH key must not replace a running VM.
  lifecycle {
    ignore_changes = [block_device, user_data]
  }
}

resource "openstack_compute_instance_v2" "node" {
  for_each = local.nodes

  name        = each.key
  flavor_name = each.value.flavor
  user_data   = local.cloud_init

  block_device {
    uuid                  = data.openstack_images_image_v2.os.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = each.value.volume_size
    boot_index            = 0
    delete_on_termination = true
  }

  network {
    port = openstack_networking_port_v2.node[each.key].id
  }

  # A newer image or another SSH key must not replace a running VM.
  lifecycle {
    ignore_changes = [block_device, user_data]
  }
}
