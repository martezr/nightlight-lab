# Look up an image by name and deploy an instance from it.
data "nightlight_image" "rocky9" {
  name = "rocky9"
}

data "nightlight_site" "example" {
  name = "us-east-1"
}

data "nightlight_subnet" "management" {
  name = "management"
}

data "nightlight_subnet" "compute" {
  name = "compute"
}

resource "nightlight_instance" "rocky9builder" {
  name         = "rocky9builder"
  description  = "Rocky Linux 9 Builder"
  cpu_cores    = 8
  cpu_sockets  = 2
  memory_mb    = 32768
  datastore_id = "defaultdatastore"
  wait_for_guest = true
  user_data = templatefile("${path.module}/userdata.sh", {
    hostname = "rocky9builder"
    fqdn     = "rocky9builder.rmslab.net"
  })
  site_id       = data.nightlight_site.example.id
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
      bridge_name  = data.nightlight_site.example.bridges[0]
      subnet_id    = data.nightlight_subnet.management.id
      model        = "virtio"
      connected    = true
    }
  ]
#   # Define the connection parameters for the provisioner
#   connection {
#     type     = "ssh"
#     user     = "mreed"
#     password = "Password123#"
#     host     = self.primary_ip_address
#   }

#   # Step 1: Upload the manifest.yaml file to the remote instance
#   provisioner "file" {
#     content = templatefile("${path.module}/openstackbootstrap.sh", {
#       hostname   = "openstackkolla01"
#       fqdn       = "openstackkolla01.rmslab.net"
#       ip_address = self.primary_ip_address
#     })
#     destination = "/home/mreed/openstackbootstrap.sh"
#   }

#   # Step 2: Run shell commands over the established SSH tunnel
#   provisioner "remote-exec" {
#     inline = [
#       "sudo apt-get update -y",
#       "sudo chmod +x /home/mreed/openstackbootstrap.sh",
#       "sudo /home/mreed/openstackbootstrap.sh"
#     ]
#   }
}
