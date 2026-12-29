# iSCSI vmkernel networking over the san01 storage network.
#
# Each ESXi host has one NIC per san01 fabric path. They follow vmnic0
# (management) and the workload NICs: with two workload NICs the paths are
# vmnic3 and vmnic4 (local.san01_first_vmnic). Each fabric gets its own
# standard vSwitch with a single uplink, an iSCSI port group and a vmkernel NIC
# with the static address nightlight reserved for that NIC.
#
# The two fabrics are separate, non-routed subnets, so iSCSI port binding is
# not needed: ESXi reaches each target portal through the vmkernel NIC on that
# portal's subnet, giving one path per fabric.

locals {
  san01_paths = data.nightlight_storage_network.san01.paths
  san01_mtu   = data.nightlight_storage_network.san01.mtu

  # Fabric NICs are attached after the instance's own NICs (management plus
  # one per workload subnet), so ESXi enumerates them after those.
  san01_first_vmnic = 1 + length(local.workload_subnets)

  # One entry per host per fabric path, keyed "<host index>-<path index>".
  san01_vnics = merge([
    for h in range(var.instance_count) : {
      for p, path in local.san01_paths : "${h}-${p}" => {
        host_index = h
        letter     = upper(substr("abcd", p, 1))
        vmnic      = "vmnic${local.san01_first_vmnic + p}"
        netmask    = cidrnetmask(path.cidr_block)
        ip = one([
          for nic in nightlight_storage_network_attachment.esxi_san01[h].interfaces :
          nic.ip_address if nic.path == path.name
        ])
      }
    }
  ]...)

  # Fabric addresses of every storage server on san01: the iSCSI target portals
  # and the NFS 4.1 remote hosts.
  san01_storage_ips = distinct(flatten([
    for att in data.nightlight_storage_network.san01.attachments : [
      for nic in att.interfaces : nic.ip_address if nic.ip_address != ""
    ] if att.instance_type == "storage"
  ]))
}

resource "vsphere_host_virtual_switch" "san01" {
  for_each = local.san01_vnics

  name             = "vSwitch-iSCSI-${each.value.letter}"
  host_system_id   = vsphere_host.esx[each.value.host_index].id
  network_adapters = [each.value.vmnic]
  active_nics      = [each.value.vmnic]
  standby_nics     = []
  mtu              = local.san01_mtu
}

resource "vsphere_host_port_group" "san01" {
  for_each = local.san01_vnics

  name                = "iSCSI-${each.value.letter}"
  host_system_id      = vsphere_host.esx[each.value.host_index].id
  virtual_switch_name = vsphere_host_virtual_switch.san01[each.key].name
}

resource "vsphere_vnic" "san01" {
  for_each = local.san01_vnics

  host      = vsphere_host.esx[each.value.host_index].id
  portgroup = vsphere_host_port_group.san01[each.key].name
  mtu       = local.san01_mtu

  ipv4 {
    ip      = each.value.ip
    netmask = each.value.netmask
    # Storage fabrics are non-routed: no gateway.
  }
}

output "san01_iscsi_portals" {
  description = "Storage server portals on san01 to add as iSCSI send targets (port 3260)."
  value       = local.san01_storage_ips
}
