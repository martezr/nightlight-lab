# ── Internet for corp: masqueraded at the two active DCs ──────────────────
# This also gives corp a default route to the internet at those DCs.

resource "nightlight_nat_rule" "corp_internet" {
  for_each     = toset(["dc1", "dc2"])
  site_id      = nightlight_site.dc[each.key].id
  type         = "masquerade"
  transport_id = data.nightlight_transport.internet.id
  vrf          = nightlight_vrf.corp.name
  description  = "corp internet breakout"
  depends_on   = [nightlight_subnet.dc]
}

# Management networks reach the internet for updates the same way.
resource "nightlight_nat_rule" "mgmt_internet" {
  for_each     = nightlight_site.dc
  site_id      = each.value.id
  type         = "masquerade"
  transport_id = data.nightlight_transport.internet.id
  subnet_id    = nightlight_subnet.dc["${each.key}-management"].id
  description  = "management internet access"
}

# ── Published services (need the instance IDs, see variables.tf) ──────────

resource "nightlight_nat_rule" "web_vip" {
  count        = var.web_vip_instance_id == "" ? 0 : 1
  site_id      = nightlight_site.dc["dc1"].id
  type         = "one-to-one"
  transport_id = data.nightlight_transport.internet.id
  instance_id  = var.web_vip_instance_id
  description  = "Public web VIP"
}

resource "nightlight_nat_rule" "partner_sftp" {
  count         = var.sftp_instance_id == "" ? 0 : 1
  site_id       = nightlight_site.dc["dc2"].id
  type          = "port-forward"
  transport_id  = data.nightlight_transport.internet.id
  instance_id   = var.sftp_instance_id
  protocol      = "tcp"
  external_port = 2222
  internal_port = 22
  description   = "Partner SFTP"
}

# ── DR: DC3's recovery copy of 10.10.10.0/24 is seen as 10.130.10.0/24 ─────

resource "nightlight_nat_rule" "dr_netmap" {
  site_id     = nightlight_site.dc["dc3"].id
  type        = "netmap"
  subnet_id   = nightlight_subnet.dc3_web_recovery.id
  external_ip = "10.130.10.0/24"
  description = "DR recovery network"
  depends_on  = [nightlight_overlay.dci_corp]
}
