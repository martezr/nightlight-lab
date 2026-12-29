# Look up an image by name and deploy an instance from it.
data "nightlight_image" "rocky9" {
  name = "Rocky Linux 9"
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

resource "nightlight_instance" "source_nfs" {
  name         = "source_nfs"
  description  = "Source NFS Server"
  cpu_cores    = 4
  cpu_sockets  = 2
  memory_mb    = 4096
  datastore_id = "defaultdatastore"
  wait_for_guest = true
  user_data = templatefile("${path.module}/userdata.sh", {
    hostname = "rmssourcenfs"
    fqdn     = "rmssourcenfs.rmslab.net"
    ssh_username = var.ssh_username
    ssh_password = var.ssh_password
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
  # Define the connection parameters for the provisioner
  connection {
    type     = "ssh"
    user     = var.ssh_username
    password = var.ssh_password
    host     = self.primary_ip_address
  }

  # Step 1: Configure the NFS server on the remote instance and write 15 GB of random data to 200 files in /export/nfs to simulate a source workload.
  provisioner "remote-exec" {
    inline = [
//      "sudo dnf update -y",
      "sudo dnf install -y nfs-utils",
      "sudo mkdir -p /export/nfs",
//      "sudo chown -R nfsnobody:nfsnobody /export/nfs",
      "sudo chmod 755 /export/nfs",
      "echo '/export/nfs *(rw,sync,no_root_squash)' | sudo tee -a /etc/exports",
      "sudo systemctl enable nfs-server",
      "sudo systemctl start nfs-server",
      "sudo systemctl status nfs-server --no-pager",
      "sudo exportfs -a",
      "sudo systemctl restart nfs-server",
      "sudo systemctl status nfs-server --no-pager",
      "sudo mkdir -p /export/nfs/source_data",
    //  "for i in $(seq 1 200); do sudo dd if=/dev/urandom of=/export/nfs/source_data/file_$i bs=1M count=75; done",
    ]
  }
}

resource "nightlight_instance" "source_appliance" {
  name         = "source_appliance"
  description  = "Source Appliance"
  cpu_cores    = 4
  cpu_sockets  = 2
  memory_mb    = 4096
  datastore_id = "defaultdatastore"
  wait_for_guest = true
  user_data = templatefile("${path.module}/userdata.sh", {
    hostname = "rmssourceappliance"
    fqdn     = "rmssourceappliance.rmslab.net"
    ssh_username = var.ssh_username
    ssh_password = var.ssh_password
  })
  site_id       = data.nightlight_site.example.id
  instance_type = "virtualmachine"
  storage_disks = [
    {
      index_number  = 0
      boot_order    = 1
      size_gb       = 30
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
  # Define the connection parameters for the provisioner
  connection {
    type     = "ssh"
    user     = var.ssh_username
    password = var.ssh_password
    host     = self.primary_ip_address
  }

  # Step 1: Add nfs client and mount the source NFS server on the remote instance
  provisioner "remote-exec" {
    inline = [
//      "sudo dnf update -y",
      "sudo dnf install -y nfs-utils",
      "sudo mkdir -p /mnt/nfs",
      "sudo mount -t nfs ${nightlight_instance.source_nfs.primary_ip_address}:/export/nfs /mnt/nfs",
      "sudo wget --no-check-certificate https://192.168.3.24:8888/agent/RMSAgent.x86_64.rpm -O /tmp/RMSAgent.x86_64.rpm",
      "sudo rpm -ivh /tmp/RMSAgent.x86_64.rpm",
    ]
  }
}

resource "nightlight_instance" "target_appliance" {
  name         = "target_appliance"
  description  = "Target Appliance"
  cpu_cores    = 4
  cpu_sockets  = 2
  memory_mb    = 4096
  datastore_id = "defaultdatastore"
  wait_for_guest = true
  user_data = templatefile("${path.module}/userdata.sh", {
    hostname = "rmstargetappliance"
    fqdn     = "rmstargetappliance.rmslab.net"
    ssh_username = var.ssh_username
    ssh_password = var.ssh_password
  })
  site_id       = data.nightlight_site.example.id
  instance_type = "virtualmachine"
  storage_disks = [
    {
      index_number  = 0
      boot_order    = 1
      size_gb       = 30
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
  # Define the connection parameters for the provisioner
  connection {
    type     = "ssh"
    user     = var.ssh_username
    password = var.ssh_password
    host     = self.primary_ip_address
  }

  # Step 1: Add nfs client and mount the target NFS server on the remote instance
  provisioner "remote-exec" {
    inline = [
//      "sudo dnf update -y",
      "sudo dnf install -y nfs-utils",
      "sudo mkdir -p /mnt/nfs",
      "sudo mount -t nfs ${nightlight_instance.target_nfs.primary_ip_address}:/export/nfs /mnt/nfs",
    ]
  }
}


resource "nightlight_instance" "target_nfs" {
  name         = "target_nfs"
  description  = "Target NFS Server"
  cpu_cores    = 4
  cpu_sockets  = 2
  memory_mb    = 4096
  datastore_id = "defaultdatastore"
  wait_for_guest = true
  user_data = templatefile("${path.module}/userdata.sh", {
    hostname = "rmstargetnfs"
    fqdn     = "rmstargetnfs.rmslab.net"
    ssh_username = var.ssh_username
    ssh_password = var.ssh_password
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
  # Define the connection parameters for the provisioner
  connection {
    type     = "ssh"
    user     = var.ssh_username
    password = var.ssh_password
    host     = self.primary_ip_address
  }

  # Step 1: Configure the NFS server on the remote instance
  provisioner "remote-exec" {
    inline = [
 //      "sudo dnf update -y",
      "sudo dnf install -y nfs-utils",
      "sudo mkdir -p /export/nfs",
//      "sudo chown -R nfsnobody:nfsnobody /export/nfs",
      "sudo chmod 755 /export/nfs",
      "echo '/export/nfs *(rw,sync,no_root_squash)' | sudo tee -a /etc/exports",
      "sudo systemctl enable nfs-server",
      "sudo systemctl start nfs-server",
      "sudo systemctl status nfs-server --no-pager",
      "sudo exportfs -a",
      "sudo systemctl restart nfs-server",
//      "sudo systemctl status nfs-server"
    ]
  }
}