# Look up an image by name and deploy an instance from it.
data "nightlight_image" "ubuntu24" {
  name = "Ubuntu 24.04 LTS"
}

data "nightlight_site" "east" {
  name = "us-east-1"
}

data "nightlight_subnet" "management" {
  name = "management"
}

data "nightlight_subnet" "compute" {
  name = "compute"
}

locals {
  morpheus_version = var.morpheus_version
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
  }
}

resource "nightlight_instance" "morpheus" {
  name         = "morpheus01"
  description  = "HPE Morpheus Enterprise"
  cpu_cores    = 8
  cpu_sockets  = 1
  memory_mb    = 32768
  datastore_id = "defaultdatastore"
  user_data = templatefile("${path.module}/userdata.sh", {
    hostname = "morpheus01"
    fqdn     = "morpheus01.rmslab.net"
  })
  site_id       = data.nightlight_site.east.id
  instance_type = "virtualmachine"
  cdroms = []

  storage_disks = [
    {
      index_number  = 0
      boot_order    = 1
      size_gb       = 80
      bus_type      = "virtio"
      datastore_id  = "defaultdatastore"
      existing_path = data.nightlight_image.ubuntu24.path
    }
  ]

  network_interfaces = [
    {
      index_number = 0
      boot_order   = 3
      bridge_name  = data.nightlight_site.east.bridges[0]
      subnet_id    = data.nightlight_subnet.management.id
      model        = "e1000"
      connected    = true
    },
    {
      index_number = 1
      boot_order   = 4
      bridge_name  = data.nightlight_site.east.bridges[0]
      model        = "e1000"
      connected    = true
      trunk = true
    }
  ]
  # # Define the connection parameters for the provisioner
  # connection {
  #   type     = "ssh"
  #   user     = "mreed"
  #   password = "Password123#"
  #   host     = self.primary_ip_address
  # }

  # # Step 1: Upload the manifest.yaml file to the remote instance
  # provisioner "file" {
  #   content = templatefile("${path.module}/bootstrap.sh", {
  #     hostname   = "morpheus01"
  #     fqdn       = "morpheus01.rmslab.net"
  #     ip_address = self.primary_ip_address
  #   })
  #   destination = "/home/mreed/bootstrap.sh"
  # }

  # provisioner "file" {
  #     source = "${path.module}/HPE_Morpheus_Enterprise_Appliance_${local.morpheus_version}_debian_x86_64_S6E64-11136.deb"
  #     destination = "/tmp/HPE_Morpheus_Enterprise_Appliance_${local.morpheus_version}_debian_x86_64_S6E64-11136.deb"
  # }

  # # Step 2: Run shell commands over the established SSH tunnel
  # provisioner "remote-exec" {
  #   inline = [
  #     "sudo apt-get update -y",
  #     "sudo dpkg -i /tmp/HPE_Morpheus_Enterprise_Appliance_8.0.13-2_debian_x86_64_S6E64-11136.deb",
  #   ]
  # }
}

resource "nightlight_instance" "morpheus_cluster_nodes" {
  count        = 2
  name         = "morpheus0${count.index + 2}"
  description  = "HPE Morpheus Enterprise"
  cpu_cores    = 8
  cpu_sockets  = 1
  memory_mb    = 32768
  datastore_id = "defaultdatastore"
  user_data = templatefile("${path.module}/userdata.sh", {
    hostname = "morpheus0${count.index + 2}"
    fqdn     = "morpheus0${count.index + 2}.rmslab.net"
  })
  site_id       = data.nightlight_site.east.id
  instance_type = "virtualmachine"
  storage_disks = [
    {
      index_number  = 0
      boot_order    = 1
      size_gb       = 80
      bus_type      = "virtio"
      datastore_id  = "defaultdatastore"
      existing_path = data.nightlight_image.ubuntu24.path
    }
  ]

  network_interfaces = [
    {
      index_number = 0
      boot_order   = 2
      bridge_name  = data.nightlight_site.east.bridges[0]
      subnet_id    = data.nightlight_subnet.management.id
      model        = "e1000"
      connected    = true
    },
    {
      index_number = 1
      boot_order   = 3
      bridge_name  = data.nightlight_site.east.bridges[0]
      model        = "e1000"
      connected    = true
      trunk = true
    }
  ]
}