# Multipath iSCSI over the "san" dual-fabric storage network.
#
# Attaching a node adds one NIC per fabric path (Fabric A 172.30.1.0/24,
# Fabric B 172.30.2.0/24), each on its own isolated, non-routed subnet, so
# MPIO gets one independent path per fabric. Each NIC gets a static address
# reserved from its path's pool.
#
# Storage networks have no DHCP. The Lighthouse hyperv policy configures the
# guest side from cluster variables built here (see lighthouse.tf):
#   san_interfaces  every node's fabric NICs as MAC=IP/prefix; each node
#                   sets the static address on the NIC with that MAC
#   iscsi_portals   the storage servers' fabric addresses; each node logs in
#                   to every target once per fabric, with MPIO enabled
#   san_mtu         the storage network's MTU (jumbo frames)

data "nightlight_storage_network" "san" {
  name = "dc1-storage"
}

locals {
  # Prefix length of each fabric path's subnet, keyed by path name.
  san_prefix = {
    for p in data.nightlight_storage_network.san.paths : p.name => split("/", p.cidr_block)[1]
  }

  san_interfaces = join(",", flatten([
    for att in nightlight_storage_network_attachment.hyperv_san : [
      for nic in att.interfaces : "${nic.mac_address}=${nic.ip_address}/${local.san_prefix[nic.path]}"
    ]
  ]))

  san_iscsi_portals = distinct(flatten([
    for att in data.nightlight_storage_network.san.attachments : [
      for nic in att.interfaces : nic.ip_address if nic.ip_address != ""
    ] if att.instance_type == "storage"
  ]))
}

resource "nightlight_storage_network_attachment" "hyperv_san" {
  count              = var.instance_count
  storage_network_id = data.nightlight_storage_network.san.id
  instance_id        = nightlight_instance.hyperv[count.index].id
  model              = "virtio"

  lifecycle {
    precondition {
      condition     = length(data.nightlight_storage_network.san.paths) == 2
      error_message = "The san storage network must have exactly 2 fabric paths so each node gets two storage NICs."
    }
  }
}

output "hyperv_san_interfaces" {
  description = "Static fabric address and MAC of each node's storage NICs; configure these in Windows (storage networks have no DHCP)."
  value = {
    for i, att in nightlight_storage_network_attachment.hyperv_san :
    nightlight_instance.hyperv[i].name => {
      for nic in att.interfaces : nic.path => {
        ip_address  = nic.ip_address
        mac_address = nic.mac_address
      }
    }
  }
}

output "san_mtu" {
  value = data.nightlight_storage_network.san.mtu
}

output "san_iscsi_portals" {
  description = "Storage server addresses on the san fabrics used as iSCSI target portals (port 3260)."
  value       = local.san_iscsi_portals
}
