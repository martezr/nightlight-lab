variable "ubuntu_instance_count" {
  description = "Number of Ubuntu VMs to deploy onto the nested ESXi cluster"
  type        = number
  default     = 6
}

variable "ubuntu_name_prefix" {
  description = "Name prefix for Ubuntu VMs (e.g. ubuntu01, ubuntu02, ...)"
  type        = string
  default     = "ubuntu"
}

variable "ubuntu_cpus" {
  description = "vCPUs per Ubuntu VM"
  type        = number
  default     = 2
}

variable "ubuntu_memory_mb" {
  description = "Memory (MB) per Ubuntu VM"
  type        = number
  default     = 4096
}

variable "ubuntu_disk_gb" {
  description = "Root disk size (GB); must be >= the OVA's disk size (10GB for the Ubuntu cloud image)"
  type        = number
  default     = 30
}

variable "ubuntu_networks" {
  description = "Workload subnets to spread the Ubuntu VMs across, round-robin (port groups from workload.tf)"
  type        = list(string)
  default     = ["compute-vlan-100", "compute-vlan-110"]
}

variable "ubuntu_ip_start_host" {
  description = "Host number within each subnet for its first VM; each further VM on that subnet gets the next address"
  type        = number
  default     = 150
}

variable "ubuntu_ip_wait_timeout_minutes" {
  description = "Minutes to wait for each Ubuntu VM to report an IP via VMware Tools (0 disables waiting)"
  type        = number
  default     = 20
}

variable "ubuntu_dns_server" {
  description = "DNS server for static IP configuration"
  type        = string
  default     = "192.168.3.3"
}

# The workload port groups only exist once workload.tf has created them on the
# hosts. The subnets must be in local.workload_subnets (instance.tf).
data "vsphere_network" "ubuntu" {
  for_each      = toset(var.ubuntu_networks)
  name          = each.key
  datacenter_id = data.vsphere_datacenter.datacenter.id
  depends_on    = [vsphere_host_port_group.workload]
}

locals {
  ubuntu_vms = {
    for i in range(var.ubuntu_instance_count) :
    format("%s%02d", var.ubuntu_name_prefix, i + 1) => {
      # Round-robin across the networks; floor(i / n) is this VM's position
      # among the VMs on the same subnet.
      network = var.ubuntu_networks[i % length(var.ubuntu_networks)]
      ip_address = cidrhost(
        data.nightlight_subnet.workload[var.ubuntu_networks[i % length(var.ubuntu_networks)]].cidr_block,
        var.ubuntu_ip_start_host + floor(i / length(var.ubuntu_networks))
      )
    }
  }
}

resource "vsphere_virtual_machine" "ubuntu" {
  for_each         = local.ubuntu_vms
  name             = each.key
  resource_pool_id = vsphere_compute_cluster.compute_cluster.resource_pool_id
  datastore_id     = vsphere_nas_datastore.nfs.id
  num_cpus         = var.ubuntu_cpus
  memory           = var.ubuntu_memory_mb
  guest_id         = "ubuntu64Guest"

  wait_for_guest_net_timeout = var.ubuntu_ip_wait_timeout_minutes

  cdrom {
    client_device = true
  }

  network_interface {
    network_id   = data.vsphere_network.ubuntu[each.value.network].id
    adapter_type = "vmxnet3"
  }

  disk {
    label            = "disk0"
    thin_provisioned = true
    size             = var.ubuntu_disk_gb
  }

  # Deploy directly from the OVF item in the content library.
  clone {
    template_uuid = vsphere_content_library_item.ubuntu_template.id
  }

  extra_config = {
    "guestinfo.userdata"          = base64encode(templatefile("${path.module}/userdata.yaml.tpl", {}))
    "guestinfo.userdata.encoding" = "base64"
    "guestinfo.metadata" = base64encode(templatefile("${path.module}/metadata.yaml.tpl", {
      hostname        = each.key
      ip_address      = each.value.ip_address
      network_cidr    = split("/", data.nightlight_subnet.workload[each.value.network].cidr_block)[1]
      default_gateway = data.nightlight_subnet.workload[each.value.network].gateway
      dns_server      = var.ubuntu_dns_server
    }))
    "guestinfo.metadata.encoding" = "base64"
  }

  lifecycle {
    precondition {
      condition     = contains(local.workload_subnets, each.value.network)
      error_message = "ubuntu_networks entries must be workload subnets listed in local.workload_subnets."
    }
  }
}

output "ubuntu_ip_addresses" {
  value = { for name, vm in vsphere_virtual_machine.ubuntu : name => vm.default_ip_address }
}
