output "site_ids" {
  value = merge(
    { for k, s in nightlight_site.dc : k => s.id },
    { for k, s in nightlight_site.branch : k => s.id },
  )
}

output "site_asns" {
  value = merge(
    { for k, s in nightlight_site.dc : k => s.asn },
    { for k, s in nightlight_site.branch : k => s.asn },
  )
}

output "overlay_links" {
  description = "Links each overlay built, once applied."
  value = {
    for o in [
      nightlight_overlay.dci_mgmt, nightlight_overlay.dci_corp, nightlight_overlay.dci_pci,
      nightlight_overlay.wan_mpls, nightlight_overlay.pci_mpls, nightlight_overlay.wan_vpn, nightlight_overlay.wan_lte,
    ] : o.name => o.link_count
  }
}

output "oob_router_transit_ip" {
  value = nightlight_oob_router.oob.transit_ip
}

output "dr_netmap" {
  value = "${nightlight_subnet.dc3_web_recovery.cidr_block} at DC3 is reached as ${nightlight_nat_rule.dr_netmap.external_ip}"
}

output "storage_arrays" {
  description = "Each DC's dual-controller array: controller A's management address and fabric addresses, and controller B's instance ID."
  value = {
    for k, s in nightlight_storage_server.dc : k => {
      management_ip = s.primary_ip_address
      fabric_ips    = { for nic in s.interfaces : nic.path => nic.ip_address }
      controller_b  = s.peer_id
    }
  }
}

# output "storage_replication" {
#   description = "The DC2 → DC3 replicated array: each side's management address and which side serves the volume."
#   value = {
#     dc2_management_ip = nightlight_storage_server.replica["dc2"].primary_ip_address
#     dc3_management_ip = nightlight_storage_server.replica["dc3"].primary_ip_address
#     primary           = nightlight_storage_replication.dc2_dc3.primary
#     port              = nightlight_storage_replication.dc2_dc3.port
#   }
# }

output "test_instance_ips" {
  description = "Address of the CirrOS test instance on each subnet, when deploy_test_instances is true."
  value       = { for k, i in nightlight_instance.test : k => i.primary_ip_address }
}
