# VM networking over the workload NICs on the external-workloads switch.
#
# Each workload NIC (vmnic1 = compute-vlan-100, vmnic2 = compute-vlan-110) is a
# Nightlight access port on its subnet's VLAN: the 802.1Q tag is stripped
# before frames reach ESXi. So each NIC gets its own standard vSwitch with a
# single uplink and an untagged (VLAN 0) port group named after the subnet,
# which VMs can attach to.

locals {
  # One entry per host per workload subnet, keyed "<host index>-<subnet name>".
  workload_portgroups = merge([
    for h in range(var.instance_count) : {
      for i, name in local.workload_subnets : "${h}-${name}" => {
        host_index = h
        subnet     = name
        vlan       = data.nightlight_subnet.workload[name].vlan_id
        vmnic      = "vmnic${i + 1}"
      }
    }
  ]...)
}

resource "vsphere_host_virtual_switch" "workload" {
  for_each = local.workload_portgroups

  name             = "vSwitch-VLAN${each.value.vlan}"
  host_system_id   = vsphere_host.esx[each.value.host_index].id
  network_adapters = [each.value.vmnic]
  active_nics      = [each.value.vmnic]
  standby_nics     = []
}

resource "vsphere_host_port_group" "workload" {
  for_each = local.workload_portgroups

  name                = each.value.subnet
  host_system_id      = vsphere_host.esx[each.value.host_index].id
  virtual_switch_name = vsphere_host_virtual_switch.workload[each.key].name
  # Untagged: Nightlight already places the NIC on the VLAN.
  vlan_id = 0
}
