variable "instance_count" {
  description = "Number of instances to deploy"
  type        = number
  default     = 3
}

variable "instance_name_prefix" {
  description = "Prefix for instance names"
  type        = string
  default     = "hyperv"
}

data "nightlight_site" "dcsite" {
  name = var.site
}

data "nightlight_subnet" "management" {
  name = var.subnet
}

# The site's leaf pair is an MLAG pair (nightlight_mlag_pair.leaves in
# ../enterprise), so each node dual-homes its management network to both
# leaves as one bonded interface.
data "nightlight_switch" "leaf_switch" {
  name = "${var.site} Leaf 1"
}

data "nightlight_switch" "leaf_switch_2" {
  name = "${var.site} Leaf 2"
}

data "nightlight_image" "windows2025" {
  name = "windows2025"
}

data "nightlight_switch" "external_switch" {
  name = "external-workloads"
}

output "ip_addresses" {
  value = { for k, v in nightlight_instance.hyperv : k => v.guest_ip_addresses }
}

resource "nightlight_instance" "hyperv" {
  count               = var.instance_count
  name                = format("%s%02d", var.instance_name_prefix, count.index + 1)
  cpu_cores           = 8
  cpu_sockets         = 2
  memory_mb           = 16384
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
      size_gb       = 65
      bus_type      = "virtio"
      datastore_id  = "defaultdatastore"
      existing_path = data.nightlight_image.windows2025.path
    },
    {
      index_number = 0
      boot_order   = 2
      size_gb      = 100
      bus_type     = "virtio"
      datastore_id = "defaultdatastore"
    }
  ]

  # NICs 0 and 1 are the two legs of bond0, one per leaf, on the management
  # subnet. The leaves fall back to active-backup until the guest forms an
  # LACP (802.3ad) team over them.
  network_interfaces = [
    {
      index_number = 0
      boot_order   = 3
      bridge_name  = data.nightlight_switch.leaf_switch.bridge_name
      subnet_id    = data.nightlight_subnet.management.id
//      bond_group   = "bond0"
      model        = "virtio"
      connected    = true
    },
    # {
    #   index_number = 1
    #   boot_order   = 4
    #   bridge_name  = data.nightlight_switch.leaf_switch_2.bridge_name
    #   subnet_id    = data.nightlight_subnet.management.id
    #   bond_group   = "bond0"
    #   model        = "virtio"
    #   connected    = true
    # },
    {
      index_number = 1
      boot_order   = 4
      bridge_name  = data.nightlight_switch.external_switch.bridge_name
      trunk        = true
      model        = "virtio"
      connected    = true
    }
  ]

  # The guest agent installs the Lighthouse agent in cluster mode with these
  # tags, which the "hyperv" cluster template's stages select on:
  #   base=windows          joindomain     (domainmember policy)
  #   role=hyperv           installhyperv  (hyperv policy)
  #   cluster_primary=true  create_cluster (hypervcluster policy), node 1 only
  # set_hostname renames the guest to the instance name first, so the node
  # names the policies pass to New-Cluster are hyperv01, hyperv02, ...
  lighthouse_extension = {
    enabled      = true
    server_url   = var.lighthouse_url
    mode         = "cluster"
    set_hostname = true
    tags = {
      base            = "windows"
      role            = "hyperv"
      cluster_primary = count.index == 0 ? "true" : "false"
    }
  }
}
