# ── Storage arrays: one dual-controller array per DC ──────────────────────
# Controllers <dc>-san-a and <dc>-san-b each have a management NIC on the
# DC's management network (an address from its pool) and a NIC on both
# fabrics of the DC's storage network (datacenters.tf).
#
# Disk 1 is NFS pool A (served by controller A), disk 2 NFS pool B
# (controller B) and disk 3 the iSCSI LUN disk. If one controller fails, the
# other serves its pool and LUNs.

resource "nightlight_storage_server" "dc" {
  for_each = local.datacenters

  name        = "${each.key}-san"
  site_id     = nightlight_site.dc[each.key].id
  subnet_id   = nightlight_subnet.dc["${each.key}-management"].id
  controllers = 2

  disks = [
    { size_gb = 300 },
    { size_gb = 5 },
    { size_gb = 10 },
  ]

  storage_network_ids = [nightlight_storage_network.dc[each.key].id]

  failover_timeout_sec = 20
  auto_failback        = true

  nfs_shares = [
    { path = "/storage/pool-a/vmstore", clients = ["*"], no_root_squash = true },
    { path = "/storage/pool-b/backups", clients = ["*"], no_root_squash = true },
  ]

  iscsi_targets = [
    { iqn = "iqn.2026-12.com.nightlight:${each.key}-vmfs01", size_gb = 4, owner = "a" },
    { iqn = "iqn.2026-12.com.nightlight:${each.key}-vmfs02", size_gb = 4, owner = "b" },
  ]
}
