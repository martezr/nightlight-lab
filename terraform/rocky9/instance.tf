# Look up an image by name and deploy an instance from it.
data "nightlight_image" "rocky9" {
  name = "Rocky Linux 9"
}

data "nightlight_site" "dcsite" {
  name = "DC1-Ashburn"
}

data "nightlight_subnet" "management" {
  name = "dc1-management"
}

data "nightlight_switch" "leaf_switch" {
  name = "${data.nightlight_site.dcsite.name} Leaf 1"
}

resource "nightlight_instance" "rocky9builder" {
  name           = "rocky9builder"
  description    = "Rocky Linux 9 Builder"
  cpu_cores      = 8
  cpu_sockets    = 2
  memory_mb      = 16384
  datastore_id   = "defaultdatastore"
  wait_for_guest = true
  user_data = templatefile("${path.module}/userdata.sh", {
    hostname = "rocky9builder"
    fqdn     = "rocky9builder.rmslab.net"
    ssh_username = var.ssh_username
    ssh_password = var.ssh_password
  })
  site_id       = data.nightlight_site.dcsite.id
  instance_type = "virtualmachine"
  storage_disks = [
    {
      index_number  = 0
      boot_order    = 1
      size_gb       = 200
      bus_type      = "virtio"
      datastore_id  = "defaultdatastore"
      existing_path = data.nightlight_image.rocky9.path
    }
  ]

  network_interfaces = [
    {
      index_number = 0
      boot_order   = 2
      bridge_name  = data.nightlight_switch.leaf_switch.bridge_name
      subnet_id    = data.nightlight_subnet.management.id
      model        = "virtio"
      connected    = true
    }
  ]

  lighthouse_extension = {
    enabled    = false
    server_url = "http://10.0.0.168:8090"
    mode       = "cluster"
    tags = {
      role = "web"
    }
  }
}
