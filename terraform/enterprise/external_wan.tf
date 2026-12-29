resource "nightlight_wan_router" "external" {
  wan_ip_address = "10.0.0.49"
  wan_netmask    = "255.255.255.0"
  wan_gateway    = "10.0.0.1"
  bgp_enabled    = true
  nat_enabled    = true
}

# // External workload network: an 802.1Q trunk on host NIC eth1 carrying all
# // VLANs. Subnets on it are not part of a site; the physical network provides
# // the gateway, DHCP and DNS.
resource "nightlight_switch" "external-workloads" {
  name        = "external-workloads"
  description = "Physical workload network (802.1Q trunk on eth1)"
  type        = "external"

  physical_uplink = {
    interface = "eth1"
    mode      = "trunk"
  }
}

resource "nightlight_subnet" "external-compute-vlan100" {
  name        = "external-compute-vlan100"
  description = "External network compute VLAN 100"
  cidr_block  = "192.168.100.0/24"
  gateway     = "192.168.100.1"
  switch_id   = nightlight_switch.external-workloads.id
  vlan_id     = 100
  dhcp_server = false
  dns_servers = ["4.2.2.2"]
}

resource "nightlight_subnet" "external-compute-vlan110" {
  name        = "external-compute-vlan110"
  description = "External network compute VLAN 110"
  cidr_block  = "192.168.110.0/24"
  gateway     = "192.168.110.1"
  switch_id   = nightlight_switch.external-workloads.id
  vlan_id     = 110
  dhcp_server = false
  dns_servers = ["4.2.2.2"]
}

resource "nightlight_subnet" "external-compute-vlan120" {
  name        = "external-compute-vlan120"
  description = "External network compute VLAN 120"
  cidr_block  = "192.168.120.0/24"
  gateway     = "192.168.120.1"
  switch_id   = nightlight_switch.external-workloads.id
  vlan_id     = 120
  dhcp_server = false
  dns_servers = ["4.2.2.2"]
}