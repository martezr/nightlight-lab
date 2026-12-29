variable "instance_count" {
  description = "Number of ESXi instances to provision"
  type        = number
  default     = 3
}

variable "boot_stagger_seconds" {
  description = "Seconds to delay each successive ESXi instance's boot, to avoid a thundering herd when they all start at once"
  type        = number
  default     = 30
}

data "nightlight_site" "example" {
  name = "us-east-1"
}

data "nightlight_subnet" "management" {
  name = "us-east-1-management"
}

data "nightlight_subnet" "compute-vlan-100" {
  name = "compute-vlan-100"
}

data "nightlight_subnet" "compute-vlan-110" {
  name = "compute-vlan-110"
}

# Workload networks on the external-workloads switch (802.1Q trunk to the
# physical network). Each ESXi host gets one NIC per VLAN subnet.
data "nightlight_switch" "external_workloads" {
  name = "external-workloads"
}

locals {
  # Order matters: these become vmnic1, vmnic2, ... after vmnic0 (management).
  workload_subnets = ["compute-vlan-100", "compute-vlan-110"]
}

data "nightlight_subnet" "workload" {
  for_each = toset(local.workload_subnets)
  name     = each.key
}

# Dual-fabric storage network; attaching adds one NIC per path. The fabric NICs
# are attached after the instance is created, so they follow the management
# and workload NICs (vmnic3 / vmnic4); see local.san01_first_vmnic in iscsi.tf.
data "nightlight_storage_network" "san01" {
  name = "san01"
}

output "ip_addresses" {
  value = nightlight_instance.esxi[*].guest_ip_addresses
}

# data "nightlight_image" "esxi_iso" {
#   name = "VMware-VMvisor-Installer-8.0U3e-24677879.x86_64.iso"
# }

locals {
  library_id = "0dbc7eaf-410c-4d11-9c8c-796ecea3f188"
}

resource "nightlight_instance" "esxi" {
  count              = var.instance_count
  name               = format("esxi%02d", count.index + 1)
  boot_type          = "uefi"
  cpu_cores          = 16
  cpu_sockets        = 2
  memory_mb          = 32768
  datastore_id       = "defaultdatastore"
  site_id            = data.nightlight_site.example.id
  wait_for_guest     = false
  instance_type      = "virtualmachine"
  start_powered_off  = true
  boot_delay_seconds = count.index * var.boot_stagger_seconds
  kickstart          = <<-EOT
    vmaccepteula

    rootpw VMware1!

    install --firstdisk --overwritevmfs

    # Unique hostname per host: ESXi derives its NFS 4.1 client owner from it, so
    # duplicate hostnames make the hosts evict each other's sessions on the NAS.
    network --bootproto=dhcp --device=vmnic0 --hostname=${format("esxi%02d", count.index + 1)}

    reboot

    %firstboot --interpreter=busybox
    esxcli network ip interface ipv4 set -i vmk0 -t dhcp
    esxcli network firewall ruleset set -e true -r sshServer
    vim-cmd hostsvc/enable_ssh
    vim-cmd hostsvc/start_ssh
    vim-cmd hostsvc/enable_esx_shell
    vim-cmd hostsvc/start_esx_shell

    # Configure and start NTP
    esxcli system ntp set --server=0.pool.ntp.org
    esxcli system ntp set --enabled=true
    esxcli system ntp start
  EOT

  storage_disks = [
    {
      index_number = 0
      boot_order   = 1
      size_gb      = 60
      bus_type     = "sata"
      datastore_id = "defaultdatastore"
    }
  ]

  network_interfaces = concat(
    [
      {
        index_number = 0
        boot_order   = 2
        bridge_name  = data.nightlight_site.example.bridges[0]
        subnet_id    = data.nightlight_subnet.management.id
        model        = "e1000e"
        connected    = true
      }
    ],
    # Workload NICs (vmnic1, vmnic2) on the external switch. They boot after
    # the disk and the management (PXE) NIC; the API renumbers boot orders to
    # 1..N, so they must be explicit and contiguous (3, 4, ...).
    [
      for i, name in local.workload_subnets : {
        index_number = i + 1
        boot_order   = i + 3
        bridge_name  = data.nightlight_switch.external_workloads.bridge_name
        subnet_id    = data.nightlight_subnet.workload[name].id
        model        = "e1000e"
        connected    = true
      }
    ]
  )
}

resource "nightlight_storage_network_attachment" "esxi_san01" {
  count              = var.instance_count
  storage_network_id = data.nightlight_storage_network.san01.id
  instance_id        = nightlight_instance.esxi[count.index].id
  # ESXi has no virtio-net driver; match the management NIC model.
  model = "e1000e"

  lifecycle {
    precondition {
      condition     = length(data.nightlight_storage_network.san01.paths) == 2
      error_message = "san01 must have exactly 2 paths so each host gets a second and third NIC."
    }
  }
}

output "san01_ip_addresses" {
  description = "Static fabric addresses per host; configure these on the vmkernel ports (storage networks have no DHCP)."
  value = {
    for i, att in nightlight_storage_network_attachment.esxi_san01 :
    nightlight_instance.esxi[i].name => { for nic in att.interfaces : nic.path => nic.ip_address }
  }
}

resource "nightlight_instance_ipxe_script" "esxi" {
  count       = var.instance_count
  instance_id = nightlight_instance.esxi[count.index].id
  # Attach the storage fabric NICs before the host boots the installer.
  depends_on  = [nightlight_storage_network_attachment.esxi_san01]
  ipxe_script = <<-EOT
    #!ipxe
    chain --autofree http://10.0.0.168:8080/files/${local.library_id}/mboot.efi -c http://10.0.0.168:8080/files/${local.library_id}/boot.cfg ks=http://169.254.169.254/kickstart/${nightlight_instance.esxi[count.index].id} ip=169.254.169.${200 + count.index} netmask=255.255.255.0
  EOT
}

data "vsphere_datacenter" "datacenter" {
  name = "RiverMeadow"
}

# Give the ESXi installer time to finish installing and reboot before
# vSphere tries to connect to the host.
resource "time_sleep" "wait_for_esxi_install" {
  depends_on      = [nightlight_instance_ipxe_script.esxi]
  create_duration = "13m"
}

data "vsphere_host_thumbprint" "thumbprint" {
  count      = var.instance_count
  address    = nightlight_instance.esxi[count.index].primary_ip_address
  insecure   = true
  depends_on = [time_sleep.wait_for_esxi_install]
}

resource "vsphere_host" "esx" {
  count      = var.instance_count
  hostname   = nightlight_instance.esxi[count.index].primary_ip_address
  username   = "root"
  password   = "VMware1!"
  license    = var.esxi_license_key
  thumbprint = data.vsphere_host_thumbprint.thumbprint[count.index].id
  cluster    = vsphere_compute_cluster.compute_cluster.id
  depends_on = [time_sleep.wait_for_esxi_install]

  lifecycle {
    ignore_changes = [thumbprint]
  }
}

resource "vsphere_nas_datastore" "nfs" {
  name            = "vmwarenfs"
  host_system_ids = vsphere_host.esx[*].id

  # NFS 4.1 session trunking: list the storage server's address on each san01
  # fabric so ESXi opens one connection per path through the matching vmkernel NIC.
  type          = "NFS41"
  remote_hosts  = local.san01_storage_ips
  remote_path   = "/storage/vmnfs"
  security_type = "AUTH_SYS"

  # The fabric addresses are only reachable once the san01 vmkernel NICs exist.
  depends_on = [vsphere_vnic.san01]
}

variable "ubuntu_ova_url" {
  description = "URL of the Ubuntu OVA to deploy as a template"
  type        = string
  default     = "https://cloud-images.ubuntu.com/releases/22.04/release/ubuntu-22.04-server-cloudimg-amd64.ova"
}

resource "vsphere_content_library" "templates" {
  name            = "ubuntu-templates"
  storage_backing = [vsphere_nas_datastore.nfs.id]
  description     = "Content library for Ubuntu OVA templates"
  depends_on      = [vsphere_nas_datastore.nfs]
}

resource "vsphere_content_library_item" "ubuntu_template" {
  name        = "ubuntu-template"
  description = "Ubuntu Server OVA"
  library_id  = vsphere_content_library.templates.id
  file_url    = var.ubuntu_ova_url
  type        = "ovf"
}

resource "vsphere_compute_cluster" "compute_cluster" {
  name          = "RMDemoCluster"
  datacenter_id = data.vsphere_datacenter.datacenter.id

  drs_enabled          = true
  drs_automation_level = "fullyAutomated"

  ha_enabled = false

  lifecycle {
    ignore_changes = [host_system_ids]
  }
}

