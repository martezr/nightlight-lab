data "nightlight_site" "dcsite" {
  name = var.site
}

data "nightlight_subnet" "management" {
  name = var.subnet
}

data "nightlight_switch" "leaf_switch" {
  name = "${var.site} Leaf 1"
}

data "nightlight_image" "windows2025" {
  name = "windows2025"
}

output "primary_ip_address" {
  value = nightlight_instance.domain_controller.guest_ip_addresses[0]
}

resource "nightlight_instance" "domain_controller" {
  name                = var.instance_name
  cpu_cores           = 4
  cpu_sockets         = 2
  memory_mb           = 8192
  datastore_id        = "defaultdatastore"
  site_id             = data.nightlight_site.dcsite.id
  wait_for_guest      = true
  guest_ready_timeout = 600
  instance_type       = "virtualmachine"
  boot_type           = "uefi"
  cdroms              = []

  storage_disks = [
    {
      index_number  = 0
      boot_order    = 1
      size_gb       = 100
      bus_type      = "virtio"
      datastore_id  = "defaultdatastore"
      existing_path = data.nightlight_image.windows2025.path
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
    enabled    = true
    server_url = var.lighthouse_url
    mode       = "cluster"
    # Rename the guest to the instance name (dc01) before installing the
    # lighthouse agent, so it registers under that name. Windows restarts once.
    set_hostname = true
    tags = {
      role = "dc"
    }
  }
}