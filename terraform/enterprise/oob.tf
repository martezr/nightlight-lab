# One out-of-band network for every site's BMCs. The OOB router connects it
# to the internet transport; site routers reach it from their default table,
# so the management networks (MAAS, vCenter) can reach the BMCs.

resource "nightlight_oob_network" "oob" {
  name       = "Out-of-band management"
  cidr_block = "10.250.0.0/24"
}

resource "nightlight_oob_router" "oob" {
  network_id = nightlight_oob_network.oob.id
  depends_on = [nightlight_site.dc]
}
