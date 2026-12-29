# ── Optional: a CirrOS test instance on every subnet ──────────────────────
# Set deploy_test_instances = true to put a 1 vCPU / 256 MB CirrOS VM on each
# subnet, for checking DHCP, routing, VRFs and the overlays end to end.
# Log in on the console as cirros / gocubsgo.

locals {
  # Workloads in the spine-leaf DCs attach to Leaf 1; branches have one bridge.
  test_instance_subnets = var.deploy_test_instances ? merge(
    {
      for k, s in local.dc_subnets : k => {
        subnet_id = nightlight_subnet.dc[k].id
        site_id   = nightlight_site.dc[s.dc].id
        bridge    = data.nightlight_switch.test_leaf[s.dc].bridge_name
      }
    },
    {
      for k, s in local.branch_subnets : k => {
        subnet_id = nightlight_subnet.branch[k].id
        site_id   = nightlight_site.branch[s.branch].id
        bridge    = nightlight_site.branch[s.branch].bridges[0]
      }
    },
    {
      "dc3-web-recovery" = {
        subnet_id = nightlight_subnet.dc3_web_recovery.id
        site_id   = nightlight_site.dc["dc3"].id
        bridge    = data.nightlight_switch.test_leaf["dc3"].bridge_name
      }
    },
    # The far end of the vm-mobility stretch: DC2's app tier on DC1's app
    # network. It should get a 10.10.20.x address and reach cirros-dc1-app
    # at layer 2.
    {
      "dc1-app-at-dc2" = {
        subnet_id = nightlight_subnet.dc["dc1-app"].id
        site_id   = nightlight_site.dc["dc2"].id
        bridge    = data.nightlight_switch.test_leaf["dc2"].bridge_name
      }
    },
  ) : {}
}

resource "nightlight_image" "cirros" {
  count = var.deploy_test_instances ? 1 : 0

  name             = "Cirros"
  description      = "CirrOS 0.6.3 x86_64"
  operating_system = "linux"
  datastore_id     = "defaultdatastore"
  source_type      = "url"
  source_url       = "https://download.cirros-cloud.net/0.6.3/cirros-0.6.3-x86_64-disk.img"
  format           = "qcow2"
  # The download is qcow2 despite its .img name. Saving it as .qcow2 makes
  # each instance a thin overlay on it instead of a full copy.
  file_name = "cirros-0.6.3-x86_64.qcow2"
}

data "nightlight_switch" "test_leaf" {
  for_each   = var.deploy_test_instances ? local.datacenters : {}
  name       = "${each.value.name} Leaf 1"
  depends_on = [nightlight_site.dc]
}

# Site routers pick up new subnets, VRFs and tunnels by polling their
# metadata config, so a gateway can lag the API by a few seconds to a minute
# under load. Wait before booting the test instances so CirrOS's one-time
# gateway check at boot finds the router ready.
resource "time_sleep" "before_test_instances" {
  count           = var.deploy_test_instances ? 1 : 0
  create_duration = "45s"

  depends_on = [
    nightlight_subnet.dc,
    nightlight_subnet.branch,
    nightlight_subnet.dc3_web_recovery,
    nightlight_vrf.corp,
    nightlight_vrf.pci,
    nightlight_site_transport_attachment.dc_backbone,
    nightlight_site_transport_attachment.dc_mpls,
    nightlight_site_transport_attachment.dc1_lte,
    nightlight_site_transport_attachment.branch_mpls,
    nightlight_site_transport_attachment.branch_lte,
    nightlight_overlay.dci_mgmt,
    nightlight_overlay.dci_corp,
    nightlight_overlay.dci_pci,
    nightlight_overlay.wan_mpls,
    nightlight_overlay.pci_mpls,
    nightlight_overlay.wan_vpn,
    nightlight_overlay.wan_lte,
    nightlight_l2_service.vm_mobility,
    nightlight_mlag_pair.leaves,
  ]
}

resource "nightlight_instance" "test" {
  for_each   = local.test_instance_subnets
  depends_on = [time_sleep.before_test_instances]

  name          = "cirros-${replace(each.key, "_", "-")}"
  description   = "CirrOS test instance on ${each.key}"
  instance_type = "virtualmachine"
  site_id       = each.value.site_id
  cpu_cores     = 1
  cpu_sockets   = 1
  memory_mb     = 256
  datastore_id  = "defaultdatastore"

  # CirrOS has no Nightlight guest agent, so there is no "ready" to wait for.
  wait_for_guest = false

  storage_disks = [
    {
      index_number  = 0
      boot_order    = 1
      size_gb       = 1
      bus_type      = "virtio"
      datastore_id  = "defaultdatastore"
      existing_path = nightlight_image.cirros[0].path
    }
  ]

  network_interfaces = [
    {
      index_number = 0
      boot_order   = 2
      bridge_name  = each.value.bridge
      subnet_id    = each.value.subnet_id
      model        = "virtio"
      connected    = true
    }
  ]
}
