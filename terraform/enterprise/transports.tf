# Every site router is on the built-in internet transport from the start.
data "nightlight_transport" "internet" {
  id = "transport-internet"
}

# The internet is a little slower and lossier than the region values alone.
resource "nightlight_internet_transport" "this" {
  extra_latency_ms = 10
  extra_jitter_ms  = 3
  extra_loss_pct   = 0.1
}

# Private DC interconnect.
resource "nightlight_transport" "backbone" {
  name          = "backbone"
  kind          = "backbone"
  provider_name = "Dark fibre"
  description   = "DC interconnect"
  cidr_block    = "10.210.0.0/24"
  mtu           = 9000
}

resource "nightlight_transport" "mpls" {
  name          = "mpls"
  kind          = "mpls"
  provider_name = "Carrier MPLS"
  cidr_block    = "10.200.0.0/22"
}

# LTE is slower and lossier than the region values alone.
resource "nightlight_transport" "lte" {
  name             = "lte"
  kind             = "lte"
  provider_name    = "Cellular"
  cidr_block       = "10.220.0.0/24"
  extra_latency_ms = 40
  extra_jitter_ms  = 8
  extra_loss_pct   = 1
}

# The backbone is faster between regions than the public paths.
resource "nightlight_transport_region_latency" "backbone_east_central" {
  transport_id = nightlight_transport.backbone.id
  region_a     = nightlight_region.us_east.id
  region_b     = nightlight_region.us_central.id
  latency_ms   = 22
}

resource "nightlight_transport_region_latency" "backbone_east_west" {
  transport_id = nightlight_transport.backbone.id
  region_a     = nightlight_region.us_east.id
  region_b     = nightlight_region.us_west.id
  latency_ms   = 52
}

resource "nightlight_transport_region_latency" "backbone_central_west" {
  transport_id = nightlight_transport.backbone.id
  region_a     = nightlight_region.us_central.id
  region_b     = nightlight_region.us_west.id
  latency_ms   = 30
}

# DCs: backbone and MPLS.
resource "nightlight_site_transport_attachment" "dc_backbone" {
  for_each       = nightlight_site.dc
  site_id        = each.value.id
  transport_id   = nightlight_transport.backbone.id
  bandwidth_mbps = 10000
}

resource "nightlight_site_transport_attachment" "dc_mpls" {
  for_each       = nightlight_site.dc
  site_id        = each.value.id
  transport_id   = nightlight_transport.mpls.id
  bandwidth_mbps = 1000
}

# Branches: MPLS where they have it, LTE everywhere.
resource "nightlight_site_transport_attachment" "branch_mpls" {
  for_each       = { for k, v in local.branches : k => v if v.mpls }
  site_id        = nightlight_site.branch[each.key].id
  transport_id   = nightlight_transport.mpls.id
  bandwidth_mbps = 100
}

resource "nightlight_site_transport_attachment" "branch_lte" {
  for_each       = nightlight_site.branch
  site_id        = each.value.id
  transport_id   = nightlight_transport.lte.id
  bandwidth_mbps = 20
}

# LTE tunnels terminate at DC1, so DC1 is on the LTE network too.
resource "nightlight_site_transport_attachment" "dc1_lte" {
  site_id        = nightlight_site.dc["dc1"].id
  transport_id   = nightlight_transport.lte.id
  bandwidth_mbps = 200
}
