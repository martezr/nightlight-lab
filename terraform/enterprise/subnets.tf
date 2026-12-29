locals {
  # The same networks in every DC, numbered from the DC's /16 (10.<octet>.0.0).
  # VLANs carry the DC number in the thousands (DC1 web is 1110, DC2 web
  # 2110) so a DC's network can be stretched to another DC without clashing
  # with that DC's own VLANs.
  dc_networks = {
    management = { third = 1, vlan = 10, vrf = "" }
    web        = { third = 10, vlan = 110, vrf = "corp" }
    app        = { third = 20, vlan = 120, vrf = "corp" }
    database   = { third = 30, vlan = 130, vrf = "corp" }
    payments   = { third = 40, vlan = 140, vrf = "pci" }
  }

  # Networks a DC gets from another DC's stretched subnet (overlays.tf, the
  # vm-mobility L2 service) instead of its own: DC2's app tier is DC1's app
  # network, 10.10.20.0/24 on VLAN 1120, so VMs keep their address when they
  # move between the two.
  dc_stretched_networks = {
    dc2 = ["app"]
  }

  # Every subnet in a DC uses the first address in the management subnet's
  # pool (10.<octet>.1.100) as its DNS server.
  dc_dns_server = {
    for dc, d in local.datacenters : dc => "10.${d.octet}.${local.dc_networks.management.third}.102"
  }

  dc_subnets = merge([
    for dc, d in local.datacenters : {
      for net, n in local.dc_networks : "${dc}-${net}" => {
        dc   = dc
        name = "${dc}-${net}"
        net  = "10.${d.octet}.${n.third}"
        vlan = d.vlan_base + n.vlan
        vrf  = n.vrf
      } if !contains(lookup(local.dc_stretched_networks, dc, []), net)
    }
  ]...)

  # Branches: a corp user network, and payments at the pci branches.
  branch_subnets = merge([
    for b, d in local.branches : merge(
      { "${b}-users" = { branch = b, name = "${b}-users", net = "10.${d.octet}.10", vlan = 110, vrf = "corp" } },
      d.pci ? { "${b}-payments" = { branch = b, name = "${b}-payments", net = "10.${d.octet}.40", vlan = 140, vrf = "pci" } } : {}
    )
  ]...)

  vrf_ids = {
    corp = nightlight_vrf.corp.id
    pci  = nightlight_vrf.pci.id
  }
}

resource "nightlight_subnet" "dc" {
  for_each = local.dc_subnets

  name          = each.value.name
  site_id       = nightlight_site.dc[each.value.dc].id
  cidr_block    = "${each.value.net}.0/24"
  vlan_id       = each.value.vlan
  dhcp_server   = true
  ip_pool_range = "${each.value.net}.100-${each.value.net}.200"
  dns_servers   = [ local.dc_dns_server[each.value.dc], "4.2.2.2"]
  vrf_id        = each.value.vrf == "" ? null : local.vrf_ids[each.value.vrf]
}

resource "nightlight_subnet" "branch" {
  for_each = local.branch_subnets

  name          = each.value.name
  site_id       = nightlight_site.branch[each.value.branch].id
  cidr_block    = "${each.value.net}.0/24"
  vlan_id       = each.value.vlan
  dhcp_server   = true
  ip_pool_range = "${each.value.net}.100-${each.value.net}.200"
  vrf_id        = each.value.vrf == "" ? null : local.vrf_ids[each.value.vrf]
}

# DR: DC3 restores DC1's web tier with its own addresses (10.10.10.0/24).
# The netmap in nat.tf lets the other sites reach it as 10.130.10.0/24.
resource "nightlight_subnet" "dc3_web_recovery" {
  name          = "dc3-web-recovery"
  description   = "Recovery copy of dc1-web"
  site_id       = nightlight_site.dc["dc3"].id
  cidr_block    = "10.10.10.0/24"
  vlan_id       = 3150
  vrf_id        = nightlight_vrf.corp.id
  dhcp_server   = true
  ip_pool_range = "10.10.10.100-10.10.10.200"
  dns_servers   = [ "4.2.2.2", local.dc_dns_server["dc3"] ]
}
