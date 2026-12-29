locals {
  datacenters = {
    dc1 = { name = "DC1-Ashburn", location = "Ashburn, VA", region = nightlight_region.us_east.id, octet = 10, vlan_base = 1000, description = "Primary datacenter" }
    dc2 = { name = "DC2-Dallas", location = "Dallas, TX", region = nightlight_region.us_central.id, octet = 20, vlan_base = 2000, description = "Active datacenter" }
    dc3 = { name = "DC3-Phoenix", location = "Phoenix, AZ", region = nightlight_region.us_west.id, octet = 30, vlan_base = 3000, description = "Warm DR site" }
  }

  # mpls: on the MPLS service. pci: takes card payments.
  branches = {
    boston    = { name = "Boston", location = "Boston, MA", region = nightlight_region.us_east.id, octet = 101, mpls = true, pci = true }
    new_york  = { name = "New-York", location = "New York, NY", region = nightlight_region.us_east.id, octet = 102, mpls = true, pci = false }
    chicago   = { name = "Chicago", location = "Chicago, IL", region = nightlight_region.us_central.id, octet = 103, mpls = true, pci = true }
    denver    = { name = "Denver", location = "Denver, CO", region = nightlight_region.us_central.id, octet = 104, mpls = false, pci = false }
    seattle   = { name = "Seattle", location = "Seattle, WA", region = nightlight_region.us_west.id, octet = 105, mpls = true, pci = false }
    san_diego = { name = "San-Diego", location = "San Diego, CA", region = nightlight_region.us_west.id, octet = 106, mpls = false, pci = false }
  }
}

# Datacenters get the spine-leaf layout (a core switch and Leaf 1, Leaf 2).
resource "nightlight_site" "dc" {
  for_each = local.datacenters

  name                    = each.value.name
  location                = each.value.location
  description             = each.value.description
  role                    = "datacenter"
  topology                = "spine-leaf"
  region_id               = each.value.region
  internet_bandwidth_mbps = 1000
}

# Branches get a single bridge.
resource "nightlight_site" "branch" {
  for_each = local.branches

  name                    = each.value.name
  location                = each.value.location
  role                    = "branch"
  topology                = "single-bridge"
  region_id               = each.value.region
  internet_bandwidth_mbps = 200
}
