# ── MLAG: each active DC's leaf pair acts as one LACP partner ─────────────
# Hypervisors dual-home with two NICs in the same bond_group, one per leaf.

data "nightlight_switch" "core" {
  for_each   = toset(["dc1", "dc2"])
  name       = "${local.datacenters[each.key].name} Core"
  depends_on = [nightlight_site.dc]
}

data "nightlight_switch" "leaf1" {
  for_each   = toset(["dc1", "dc2"])
  name       = "${local.datacenters[each.key].name} Leaf 1"
  depends_on = [nightlight_site.dc]
}

data "nightlight_switch" "leaf2" {
  for_each   = toset(["dc1", "dc2"])
  name       = "${local.datacenters[each.key].name} Leaf 2"
  depends_on = [nightlight_site.dc]
}

resource "nightlight_mlag_pair" "leaves" {
  for_each            = toset(["dc1", "dc2"])
  name                = "${each.key}-leaves"
  primary_switch_id   = data.nightlight_switch.leaf1[each.key].id
  secondary_switch_id = data.nightlight_switch.leaf2[each.key].id
  uplink_switch_id    = data.nightlight_switch.core[each.key].id
  lacp_rate           = "fast"
}

# ── Storage: two unrouted fabrics per DC at MTU 9000 ──────────────────────

resource "nightlight_storage_network" "dc" {
  for_each    = local.datacenters
  name        = "${each.key}-storage"
  description = "${each.value.name} iSCSI multipath and NFS"
  site_id     = nightlight_site.dc[each.key].id
  mtu         = 9000

  paths = [
    { name = "fabric-a", cidr_block = "10.${each.value.octet}.201.0/24" },
    { name = "fabric-b", cidr_block = "10.${each.value.octet}.202.0/24" },
  ]
}
