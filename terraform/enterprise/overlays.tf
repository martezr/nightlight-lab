locals {
  dc_ids     = [for k in ["dc1", "dc2", "dc3"] : nightlight_site.dc[k].id]
  active_dcs = [nightlight_site.dc["dc1"].id, nightlight_site.dc["dc2"].id]
}

# ── DC interconnect: a full mesh per routing table over the backbone ───────

resource "nightlight_overlay" "dci_mgmt" {
  name            = "dci-mgmt"
  description     = "Management networks between the DCs (default table)"
  type            = "routed"
  protocol        = "gre"
  topology        = "full-mesh"
  member_site_ids = local.dc_ids
  transport_ids   = [nightlight_transport.backbone.id]
  bfd             = true
  depends_on      = [nightlight_site_transport_attachment.dc_backbone]
}

resource "nightlight_overlay" "dci_corp" {
  name            = "dci-corp"
  type            = "routed"
  protocol        = "gre"
  topology        = "full-mesh"
  member_site_ids = local.dc_ids
  transport_ids   = [nightlight_transport.backbone.id]
  vrf_id          = nightlight_vrf.corp.id
  bfd             = true
  depends_on      = [nightlight_site_transport_attachment.dc_backbone]
}

resource "nightlight_overlay" "dci_pci" {
  name            = "dci-pci"
  type            = "routed"
  protocol        = "gre"
  topology        = "full-mesh"
  member_site_ids = local.dc_ids
  transport_ids   = [nightlight_transport.backbone.id]
  vrf_id          = nightlight_vrf.pci.id
  bfd             = true
  depends_on      = [nightlight_site_transport_attachment.dc_backbone]
}

# ── WAN: branches to the DCs. local_pref sets the failover order: ───────────
#    MPLS (300) → WireGuard over the internet (200) → IPsec over LTE (100).

resource "nightlight_overlay" "wan_mpls" {
  name          = "wan-mpls"
  type          = "routed"
  protocol      = "gre"
  topology      = "hub-spoke"
  hub_site_ids  = local.active_dcs
  member_roles  = ["branch"]
  transport_ids = [nightlight_transport.mpls.id]
  vrf_id        = nightlight_vrf.corp.id
  local_pref    = 300
  bfd           = true
  depends_on    = [nightlight_site_transport_attachment.dc_mpls, nightlight_site_transport_attachment.branch_mpls]
}

resource "nightlight_overlay" "pci_mpls" {
  name            = "pci-mpls"
  type            = "routed"
  protocol        = "gre"
  topology        = "hub-spoke"
  hub_site_ids    = local.active_dcs
  member_site_ids = [for k, v in local.branches : nightlight_site.branch[k].id if v.pci]
  transport_ids   = [nightlight_transport.mpls.id]
  vrf_id          = nightlight_vrf.pci.id
  local_pref      = 300
  bfd             = true
  depends_on      = [nightlight_site_transport_attachment.dc_mpls, nightlight_site_transport_attachment.branch_mpls]
}

resource "nightlight_overlay" "wan_vpn" {
  name          = "wan-vpn"
  type          = "s2svpn"
  protocol      = "wireguard"
  topology      = "hub-spoke"
  hub_site_ids  = local.active_dcs
  member_roles  = ["branch"]
  transport_ids = [data.nightlight_transport.internet.id]
  vrf_id        = nightlight_vrf.corp.id
  local_pref    = 200
  bfd           = true
  depends_on    = [nightlight_site.branch]
}

resource "nightlight_overlay" "wan_lte" {
  name          = "wan-lte"
  type          = "s2svpn"
  protocol      = "ipsec"
  topology      = "hub-spoke"
  hub_site_ids  = [nightlight_site.dc["dc1"].id]
  member_roles  = ["branch"]
  transport_ids = [nightlight_transport.lte.id]
  vrf_id        = nightlight_vrf.corp.id
  local_pref    = 100
  depends_on    = [nightlight_site_transport_attachment.branch_lte, nightlight_site_transport_attachment.dc1_lte]
}

# ── Stretched L2: DC1 and DC2 share one app network ────────────────────────
# 10.10.20.0/24 (VLAN 1120, gateway 10.10.20.1 answered at both DCs with the
# same anycast MAC) is DC2's app tier as well as DC1's; DC2 has no app subnet
# of its own (dc_stretched_networks in subnets.tf).

resource "nightlight_l2_service" "vm_mobility" {
  name         = "vm-mobility"
  kind         = "e-lan"
  subnet_id    = nightlight_subnet.dc["dc1-app"].id
  transport_id = nightlight_transport.backbone.id
  site_ids     = [nightlight_site.dc["dc1"].id, nightlight_site.dc["dc2"].id]
  vni          = 10100
  depends_on   = [nightlight_site_transport_attachment.dc_backbone]
}
