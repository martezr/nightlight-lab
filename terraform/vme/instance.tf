# Look up an image by name and deploy an instance from it.
data "nightlight_image" "ubuntu24" {
  name = "Ubuntu 24.04 LTS"
}

data "nightlight_site" "virginia" {
  name = "Virginia"
}

data "nightlight_subnet" "management" {
  name = "virginia-management"
}

data "nightlight_subnet" "compute" {
  name = "virginia-compute"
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
  memory_mb    = 32768
  datastore_id = "defaultdatastore"
  user_data = templatefile("${path.module}/userdata.sh", {
    hostname = "vme01"
    fqdn     = "vme01.rmslab.net"
  })
  site_id       = data.nightlight_site.virginia.id
  instance_type = "virtualmachine"
  cdroms = [
    {
      index_number = 0
      boot_order   = 2
      connected    = true
      path         = data.nightlight_image.vme.path
    }
  ]

  storage_disks = [
    {
      index_number  = 0
      boot_order    = 1
      size_gb       = 200
      bus_type      = "virtio"
      datastore_id  = "defaultdatastore"
      existing_path = data.nightlight_image.ubuntu24.path
    }
  ]

  network_interfaces = [
    {
      index_number = 0
      boot_order   = 3
      bridge_name  = data.nightlight_site.virginia.bridges[0]
      subnet_id    = data.nightlight_subnet.management.id
      model        = "e1000"
      connected    = true
    },
    {
      index_number = 1
      boot_order   = 4
      bridge_name  = data.nightlight_site.virginia.bridges[0]
      model        = "e1000"
      connected    = true
      trunk = true
    }
  ]
  # Define the connection parameters for the provisioner
  connection {
    type     = "ssh"
    user     = var.ssh_username
    password = var.ssh_password
    host     = self.primary_ip_address
  }

  # Step 1: Upload the manifest.yaml file to the remote instance
  provisioner "file" {
    content = templatefile("${path.module}/bootstrap.sh", {
      hostname   = "vme01"
      fqdn       = "vme01.rmslab.net"
      ip_address = self.primary_ip_address
    })
    destination = "/home/${var.ssh_username}/bootstrap.sh"
  }

  # Step 2: Run shell commands over the established SSH tunnel
  provisioner "remote-exec" {
    inline = [
      # Wait for cloud-init (which runs apt on first boot) to finish; exit code 2 = done with warnings
      "sudo cloud-init status --wait || true",
      # Block on the apt/dpkg locks (e.g. unattended-upgrades) instead of failing immediately
      "sudo apt-get -o DPkg::Lock::Timeout=600 update -y",
      "sudo mkdir -p /mnt/demo && (mountpoint -q /mnt/demo || sudo mount -o ro /dev/sr0 /mnt/demo) && sudo apt-get -o DPkg::Lock::Timeout=600 install -y -f /mnt/demo/hpe-vm*.deb",
      "sudo chmod +x /home/${var.ssh_username}/bootstrap.sh && sudo /home/${var.ssh_username}/bootstrap.sh ${local.vme_images[local.vme_version].qcow2}"
    ]
  }
}

resource "nightlight_instance" "vme_cluster_nodes" {
  count        = 2
  name         = "vme0${count.index + 2}"
  description  = "HPE Morpheus VM Essentials"
  cpu_cores    = 16
  cpu_sockets  = 1
  memory_mb    = 32768
  datastore_id = "defaultdatastore"
  user_data = templatefile("${path.module}/userdata.sh", {
    hostname = "vme0${count.index + 2}"
    fqdn     = "vme0${count.index + 2}.rmslab.net"
  })
  site_id       = data.nightlight_site.virginia.id
  instance_type = "virtualmachine"
  storage_disks = [
    {
      index_number  = 0
      boot_order    = 1
      size_gb       = 200
      bus_type      = "virtio"
      datastore_id  = "defaultdatastore"
      existing_path = data.nightlight_image.ubuntu24.path
    }
  ]

  network_interfaces = [
    {
      index_number = 0
      boot_order   = 2
      bridge_name  = data.nightlight_site.virginia.bridges[0]
      subnet_id    = data.nightlight_subnet.management.id
      model        = "e1000"
      connected    = true
    },
    {
      index_number = 1
      boot_order   = 3
      bridge_name  = data.nightlight_site.virginia.bridges[0]
      model        = "e1000"
      connected    = true
      trunk = true
    }
  ]
}