# Look up an image by name and deploy an instance from it.
data "nightlight_image" "hvm_os" {
  //  name = "Ubuntu 24.04 LTS"
  name = "HPE_HVM_Install_26.04_S6E64-11270.iso"
}

data "nightlight_site" "dcsite" {
  name = var.site
}

data "nightlight_subnet" "management" {
  name = var.subnet
}

data "nightlight_switch" "leaf_switch" {
  name = "${var.site} Leaf 1"
}

# Second NIC (ens2): the compute-vlan-110 workload network on the
# external-workloads switch (802.1Q trunk to the physical network).
data "nightlight_switch" "external_workloads" {
  name = "external-workloads"
}

data "nightlight_subnet" "compute-vlan-110" {
  name = "external-compute-vlan110"
}

data "nightlight_image" "vme" {
  name = local.vme_images[local.vme_version].iso
}

locals {
  vme_version = var.vme_version
  vme_images = {
    "8.1.2" = {
      iso   = "HPE_VM_Essentials_SW_image_v8.1.2_S5Q83-11075.iso"
      qcow2 = "hpe-vm-essentials-8.1.2-1.qcow2.gz"
    }
    "9.0.0" = {
      iso   = "HPE_VM_Essentials_SW_image_v9.0.0_S5Q83-11075.iso"
      qcow2 = "hpe-vm-essentials-9.0.0-1.qcow2.gz"
    }
    "9.0.2" = {
      iso   = "HPE_VM_Essentials_SW_image_v9.0.2_0_S5Q83-11086.iso"
      qcow2 = "hpe-vm-essentials-9.0.2-1.qcow2.gz"
    }
    "9.1.0" = {
      iso   = "HPE_Morpheus_Manager_SW_image_v9.1.0-1_S5Q83-11089.iso"
      qcow2 = "HPE_Morpheus_Manager-9.1.0-1.qcow2.gz"
    }
  }
}

resource "nightlight_instance" "vme" {
  name         = "vme01"
  description  = "HPE Morpheus VM Essentials"
  cpu_cores    = 16
  cpu_sockets  = 1
  memory_mb    = 65536
  datastore_id = "defaultdatastore"
  # Ubuntu autoinstall config for the HVM installer ISO, served as EC2-style
  # user-data by the metadata service at 169.254.169.254.
  user_data = templatefile("${path.module}/autoinstall.yaml.tftpl", {
    hostname = "vme01"
    fqdn     = "vme01.rmslab.net"
    ssh_username = var.ssh_username
    ssh_password = var.ssh_password
  })
  # The guest agent only comes up after the OS install finishes, so don't
  # block here; nightlight_instance_boot_commands.autoinstall waits instead.
  wait_for_guest = false
  site_id        = data.nightlight_site.dcsite.id
  instance_type  = "virtualmachine"
  cdroms = [
    {
      index_number = 0
      boot_order   = 2
      connected    = true
      path         = data.nightlight_image.hvm_os.path
    },
    {
      index_number = 1
      boot_order   = 5
      connected    = true
      path         = data.nightlight_image.vme.path
    }
  ]

  storage_disks = [
    {
      index_number = 0
      boot_order   = 1
      size_gb      = 200
      bus_type     = "virtio"
      datastore_id = "defaultdatastore"
    }
  ]

  network_interfaces = [
    {
      index_number = 0
      boot_order   = 3
      bridge_name  = data.nightlight_switch.leaf_switch.bridge_name
      subnet_id    = data.nightlight_subnet.management.id
      model        = "virtio"
      connected    = true
    },
    {
      index_number = 1
      boot_order   = 4
      bridge_name  = data.nightlight_switch.external_workloads.bridge_name
      //      subnet_id    = data.nightlight_subnet.compute-vlan-110.id
      trunk = true
      # The guest names NICs by PCI placement, not order; the management NIC
      # is pinned to ens1 by MAC in autoinstall.yaml.tftpl.
      model     = "e1000e"
      connected = true
    }
  ]
}

resource "nightlight_instance" "vme_cluster_nodes" {
  count        = 2
  name         = "vme0${count.index + 2}"
  description  = "HPE Morpheus VM Essentials"
  cpu_cores    = 16
  cpu_sockets  = 1
  memory_mb    = 65536
  datastore_id = "defaultdatastore"
  user_data = templatefile("${path.module}/autoinstall.yaml.tftpl", {
    hostname = "vme0${count.index + 2}"
    fqdn     = "vme0${count.index + 2}.rmslab.net"
    ssh_username = var.ssh_username
    ssh_password = var.ssh_password
  })
  wait_for_guest = false
  site_id        = data.nightlight_site.dcsite.id
  instance_type  = "virtualmachine"
  cdroms = [
    {
      index_number = 0
      boot_order   = 2
      connected    = true
      path         = data.nightlight_image.hvm_os.path
    },
    {
      index_number = 1
      boot_order   = 5
      connected    = true
      path         = data.nightlight_image.vme.path
    }
  ]

  storage_disks = [
    {
      index_number = 0
      boot_order   = 1
      size_gb      = 200
      bus_type     = "virtio"
      datastore_id = "defaultdatastore"
    }
  ]

  network_interfaces = [
    {
      index_number = 0
      boot_order   = 3
      bridge_name  = data.nightlight_switch.leaf_switch.bridge_name
      subnet_id    = data.nightlight_subnet.management.id
      model        = "virtio"
      connected    = true
    },
    {
      index_number = 1
      boot_order   = 4
      bridge_name  = data.nightlight_switch.external_workloads.bridge_name
      trunk        = true
      //      subnet_id    = data.nightlight_subnet.compute-vlan-110.id
      # The guest names NICs by PCI placement, not order; the management NIC
      # is pinned to ens1 by MAC in autoinstall.yaml.tftpl.
      model     = "e1000e"
      connected = true
    }

  ]
}

locals {
  # Keys are built from literals/indexes so for_each is known at plan time.
  vme_instance_ids = merge(
    { vme01 = nightlight_instance.vme.id },
    { for i, node in nightlight_instance.vme_cluster_nodes : "vme0${i + 2}" => node.id }
  )
}

# Multipath storage over the dc1-storage dual-fabric storage network.
#
# Attaching a node adds one NIC per fabric path (Fabric A and Fabric B), each
# on its own isolated, non-routed subnet, so multipathing gets one independent
# path per fabric. Each NIC gets a static address reserved from its path's
# pool. These NICs are kept out of nightlight_instance.network_interfaces, so
# attaching does not replace the instances.
#
# Storage networks have no DHCP: the guest must set the addresses listed in
# vme_storage_interfaces on the NICs with the matching MACs.
data "nightlight_storage_network" "storage" {
  name = "dc1-storage"
}

resource "nightlight_storage_network_attachment" "vme_storage" {
  for_each           = local.vme_instance_ids
  storage_network_id = data.nightlight_storage_network.storage.id
  instance_id        = each.value
  model              = "virtio"

  lifecycle {
    precondition {
      condition     = length(data.nightlight_storage_network.storage.paths) == 2
      error_message = "The dc1-storage storage network must have exactly 2 fabric paths so each node gets one storage NIC per fabric."
    }
  }
}

output "vme_storage_interfaces" {
  description = "Static fabric address and MAC of each node's storage NICs, keyed by node and fabric path."
  value = {
    for name, att in nightlight_storage_network_attachment.vme_storage : name => {
      for nic in att.interfaces : nic.path => {
        ip_address  = nic.ip_address
        mac_address = nic.mac_address
      }
    }
  }
}

# Drive the HVM installer's GRUB menu (the blank disk falls through to the
# mounted ISO) and point Subiquity at the instance's user_data autoinstall
# config. Then wait for the guest agent, which the installed OS sets up on
# first boot, so downstream resources only run once the install is done.
resource "nightlight_instance_boot_commands" "autoinstall" {
  for_each            = local.vme_instance_ids
  instance_id         = each.value
  wait_for_guest      = true
  guest_ready_timeout = 3600

  boot_commands = [
    # Tap <up> once a second while firmware and GRUB load. The first keypress
    # GRUB sees cancels its countdown, so the installer doesn't auto-start
    # (landing on the language screen), and <up> keeps the first entry
    # ("Try or Install") selected.
    {
      keys             = "<up>"
      count            = 45
      pause_between_ms = 1000
      pause_after_ms   = 2000
    },
    # Edit the entry, go down to the `linux /casper/vmlinuz ...` line, and
    # jump to the end of it (GRUB's Ctrl+E).
    {
      keys           = "e"
      pause_after_ms = 2000
    },
    {
      keys             = "<down>"
      count            = 3
      pause_between_ms = 300
      pause_after_ms   = 1000
    },
    {
      keys           = "<ctrl+e>"
      pause_after_ms = 1000
    },
    # Force cloud-init's EC2 datasource so the installer reads the instance's
    # user_data (the autoinstall config) from the Nightlight metadata service.
    # Subiquity only picks up `autoinstall:` from user-data.
    {
      keys           = " autoinstall ci.ds=Ec2"
      pause_after_ms = 1000
    },
    # Boot the edited entry.
    {
      keys = "<f10>"
    },
  ]
}

resource "terraform_data" "vme_bootstrap" {
  depends_on = [nightlight_instance_boot_commands.autoinstall]

  # Define the connection parameters for the provisioner
  connection {
    type     = "ssh"
    user     = var.ssh_username
    password = var.ssh_password
    host     = nightlight_instance.vme.primary_ip_address
  }

  # Step 1: Upload the manifest.yaml file to the remote instance
  provisioner "file" {
    content = templatefile("${path.module}/bootstrap.sh", {
      hostname   = "vme01"
      fqdn       = "vme01.rmslab.net"
      ip_address = nightlight_instance.vme.primary_ip_address
      ssh_username = var.ssh_username
      ssh_password = var.ssh_password
    })
    destination = "/home/${var.ssh_username}/bootstrap.sh"
  }

  # Step 2: Run shell commands over the established SSH tunnel
  provisioner "remote-exec" {
    inline = [
      "sudo apt-get update -y",
      "sudo mkdir /mnt/demo && sudo mount /dev/sr1 /mnt/demo",
      "sudo chmod +x /home/${var.ssh_username}/bootstrap.sh && sudo /home/${var.ssh_username}/bootstrap.sh ${local.vme_images[local.vme_version].qcow2}"
    ]
  }
}
