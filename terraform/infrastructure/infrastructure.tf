# Values between two sites in the same region.
resource "nightlight_region" "us-east-1" {
  name        = "us-east-1"
  description = "US East"
  latency_ms  = 2
  jitter_ms   = 1
}

resource "nightlight_region" "us-west-1" {
  name        = "us-west-1"
  description = "US West"
  latency_ms  = 2
  jitter_ms   = 1
}


resource "nightlight_wan_router" "external" {
  wan_ip_address = "10.0.0.48"
  wan_netmask    = "255.255.255.0"
  wan_gateway    = "10.0.0.1"
  # static_routes = [
  #   {
  #     destination = "192.168.128.0/23"
  #     gateway     = "172.16.100.2"
  #   },
  #   {
  #     destination = "192.168.130.0/23"
  #     gateway     = "172.16.100.3"
  #   }
  # ]
}

// US East 1 Site
resource "nightlight_site" "virginia" {
  name     = "virginia"
  region_id = nightlight_region.us-east-1.id
  role = "datacenter"
}

# resource "nightlight_subnet" "virginia-management" {
#   name          = "virginia-management"
#   description   = "management subnet"
#   cidr_block    = "192.168.128.0/24"
#   gateway       = "192.168.128.1"
#   dhcp_server   = true
#   ip_pool_range = "192.168.128.100-192.168.128.200"
#   dns_servers   = ["4.2.2.2", "8.8.8.8"]
#   site_id       = nightlight_site.virginia.id
#   vlan_id       = 1
# }

# resource "nightlight_subnet" "virginia-compute" {
#   name          = "virginia-compute"
#   description   = "compute subnet"
#   cidr_block    = "192.168.129.0/24"
#   gateway       = "192.168.129.1"
#   dhcp_server   = true
#   ip_pool_range = "192.168.129.100-192.168.129.200"
#   dns_servers   = ["4.2.2.2", "8.8.8.8"]
#   site_id       = nightlight_site.virginia.id
#   vlan_id       = 2
# }

# // US West 1 Site
# resource "nightlight_site" "us-west-1" {
#   name       = "us-west-1"
#   region_id  = nightlight_region.us-east-1.id
#   topology   = "single-bridge"
#   depends_on = [nightlight_site.virginia]
# }

# resource "nightlight_subnet" "us-west-1-management" {
#   name          = "us-west-1-management"
#   description   = "management subnet"
#   cidr_block    = "192.168.130.0/24"
#   gateway       = "192.168.130.1"
#   dhcp_server   = true
#   ip_pool_range = "192.168.130.100-192.168.130.200"
#   dns_servers   = ["4.2.2.2", "8.8.8.8"]
#   site_id       = nightlight_site.us-west-1.id
#   vlan_id       = 3
# }

# resource "nightlight_subnet" "us-west-1-compute" {
#   name          = "us-west-1-compute"
#   description   = "compute subnet"
#   cidr_block    = "192.168.131.0/24"
#   gateway       = "192.168.131.1"
#   dhcp_server   = true
#   ip_pool_range = "192.168.131.100-192.168.131.200"
#   dns_servers   = ["4.2.2.2", "8.8.8.8"]
#   site_id       = nightlight_site.us-west-1.id
#   vlan_id       = 4
# }

# // External workload network: an 802.1Q trunk on host NIC eth1 carrying all
# // VLANs. Subnets on it are not part of a site; the physical network provides
# // the gateway, DHCP and DNS.
# resource "nightlight_switch" "external-workloads" {
#   name        = "external-workloads"
#   description = "Physical workload network (802.1Q trunk on eth1)"
#   type        = "external"

#   physical_uplink = {
#     interface = "eth1"
#     mode      = "trunk"
#     # allowed_vlans omitted: the trunk carries all VLANs.
#   }
# }

# locals {
#   compute_vlans = [100, 110, 120]
# }

# resource "nightlight_subnet" "compute-vlan" {
#   for_each = toset([for v in local.compute_vlans : tostring(v)])

#   name        = "compute-vlan-${each.key}"
#   description = "Compute VLAN ${each.key} on the physical network"
#   cidr_block  = "192.168.${each.key}.0/24"
#   gateway     = "192.168.${each.key}.1"
#   vlan_id     = tonumber(each.key)
#   switch_id   = nightlight_switch.external-workloads.id
# }

# resource "nightlight_datastore" "localstorage" {
#   name        = "localdatastore"
#   description = "Default nightlight cloud datastore"
#   path        = "/opt/nightlightdata"
#   type        = "local"
# }

# # A dual-fabric storage network with jumbo frames.
# resource "nightlight_storage_network" "san01" {
#   name        = "san01"
#   description = "Dual-fabric iSCSI/NFS storage network"
#   mtu         = 9000

#   paths = [
#     { name = "Fabric A", cidr_block = "172.30.1.0/24" },
#     { name = "Fabric B", cidr_block = "172.30.2.0/24" },
#   ]
# }

# resource "nightlight_storage_server" "nas" {
#   name      = "nas01"
#   site_id   = nightlight_site.virginia.id
#   subnet_id = nightlight_subnet.virginia-management.id

#   disks = [
#     { size_gb = 500, datastore_id = "defaultdatastore" },
#   ]

#   # The appliance configures its fabric addresses automatically.
#   storage_network_ids = [nightlight_storage_network.san01.id]

#   nfs_shares = [
#     {
#       path    = "/storage/vmnfs"
#       clients = ["*"]
#       sync    = true
#       no_root_squash = true
#     }
#   ]

#   iscsi_targets = [
#     {
#       iqn           = "iqn.2026-01.com.nightlight:lun1"
#       path          = "/storage/lun1.img"
#       size_gb       = 100
#       initiator_acl = ["iqn.1998-01.com.vmware:esxi01"]
#     },
#   ]
# }

# output "nas_fabric_ips" {
#   value = nightlight_storage_server.nas.interfaces[*].ip_address
# }

