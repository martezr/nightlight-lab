resource "hpe_morpheus_group" "rmslab" {
  name     = "rmslab"
  code     = "rmslab"
  location = "lab"
  depends_on = [ nightlight_instance.vme ]
}

resource "hpe_morpheus_cloud" "example" {
  name       = "vmecloud"
  tenant_id  = 1
  group_id   = hpe_morpheus_group.rmslab.id
  enabled    = true
  location   = "us-east-1"
  visibility = "public"

  agent_install_mode       = "ssh"
  appliance_url            = "https://${local.vmemanager}"
  auto_recover_power_state = true
  import_existing_vms      = "off"
  costing_mode             = "costing"
  guidance_mode            = "off"
  security_mode            = "off"
  keyboard_layout          = "us"

  config_hvm = {
    certificate_provider          = "internal"
    enable_network_type_selection = false
  }
  depends_on = [ nightlight_instance.vme ]
}

data "hpe_morpheus_cluster_layout" "hvmcluster" {
  name = "HVM 1.3 Cluster on HVM/Ubuntu 24.04"
//  name = "HVM 2.0 Cluster on HVM/Ubuntu 26.04"
  depends_on = [ nightlight_instance.vme ]
}

locals {
  vme_nodes = concat(
    [
      {
        name = "vme01"
        ip   = nightlight_instance.vme.primary_ip_address
      }
    ],
    [for node in nightlight_instance.vme_cluster_nodes : {
      name = node.name
      ip   = node.primary_ip_address
    }]
  )

}

# Single cluster containing all three VME nodes.
resource "hpe_morpheus_cluster" "example_hvm" {
  count       = var.single_cluster ? 1 : 0
  name        = "vmecluster"
  description = "Demonstration cluster for HPE Morpheus VM Essentials"
  cloud_id    = hpe_morpheus_cloud.example.id
  group_id    = hpe_morpheus_group.rmslab.id
  layout_id   = data.hpe_morpheus_cluster_layout.hvmcluster.id

  config_hvm = {
    create_user       = false
    dynamic_placement = false
    cpu_arch          = "x86_64"
    cpu_model         = "host-model"
    power_policy      = "performance"
  }

  server = {
    service_plan_id          = 2
    ssh_port                 = 22
    ssh_username             = var.ssh_username
    ssh_password_wo          = var.ssh_password
    management_net_interface = "enp1s0"

    ssh_hosts  = local.vme_nodes
    visibility = "private"
  }
  depends_on = [ nightlight_instance.vme ]
}

# Three separate single-node clusters, one per VME node.
#
# These are written as three explicit resources (rather than a count/for_each
# loop indexing into a computed list) because this provider's generated
# schema rejects the ssh_hosts object outright when it's derived through a
# count.index/each.value lookup on computed data: Terraform's static config
# validation can't push the list's element type through that kind of
# indexing, so the object arrives as fully-dynamic/untyped and the provider
# reports the name/ip attributes as unset even though they're just
# known-after-apply. Building the object as an inline literal here (as
# example_hvm above does for the combined list) keeps the type concrete.
resource "hpe_morpheus_cluster" "example_hvm_separate_vme01" {
  count       = var.single_cluster ? 0 : 1
  name        = "vmecluster-vme01"
  description = "Demonstration cluster for HPE Morpheus VM Essentials"
  cloud_id    = hpe_morpheus_cloud.example.id
  group_id    = hpe_morpheus_group.rmslab.id
  layout_id   = data.hpe_morpheus_cluster_layout.hvmcluster.id

  config_hvm = {
    create_user       = false
    dynamic_placement = false
    cpu_arch          = "x86_64"
    cpu_model         = "host-model"
    power_policy      = "performance"
  }

  server = {
    service_plan_id          = 2
    ssh_port                 = 22
    ssh_username             = var.ssh_username
    ssh_password_wo          = var.ssh_password
    management_net_interface = "enp1s0"

    ssh_hosts = [
      {
        name = "vme01"
        ip   = nightlight_instance.vme.primary_ip_address
      }
    ]
    visibility = "private"
  }
  depends_on = [ nightlight_instance.vme ]
}

resource "hpe_morpheus_cluster" "example_hvm_separate_vme02" {
  count       = var.single_cluster ? 0 : 1
  name        = "vmecluster-vme02"
  description = "Demonstration cluster for HPE Morpheus VM Essentials"
  cloud_id    = hpe_morpheus_cloud.example.id
  group_id    = hpe_morpheus_group.rmslab.id
  layout_id   = data.hpe_morpheus_cluster_layout.hvmcluster.id

  config_hvm = {
    create_user       = false
    dynamic_placement = false
    cpu_arch          = "x86_64"
    cpu_model         = "host-model"
    power_policy      = "performance"
  }

  server = {
    service_plan_id          = 2
    ssh_port                 = 22
    ssh_username             = var.ssh_username
    ssh_password_wo          = var.ssh_password
    management_net_interface = "enp1s0"

    ssh_hosts = [
      {
        name = nightlight_instance.vme_cluster_nodes[0].name
        ip   = nightlight_instance.vme_cluster_nodes[0].primary_ip_address
      }
    ]
    visibility = "private"
  }
  depends_on = [ nightlight_instance.vme ]
}

resource "hpe_morpheus_cluster" "example_hvm_separate_vme03" {
  count       = var.single_cluster ? 0 : 1
  name        = "vmecluster-vme03"
  description = "Demonstration cluster for HPE Morpheus VM Essentials"
  cloud_id    = hpe_morpheus_cloud.example.id
  group_id    = hpe_morpheus_group.rmslab.id
  layout_id   = data.hpe_morpheus_cluster_layout.hvmcluster.id

  config_hvm = {
    create_user       = false
    dynamic_placement = false
    cpu_arch          = "x86_64"
    cpu_model         = "host-model"
    power_policy      = "performance"
  }

  server = {
    service_plan_id          = 2
    ssh_port                 = 22
    ssh_username             = var.ssh_username
    ssh_password_wo          = var.ssh_password
    management_net_interface = "enp1s0"

    ssh_hosts = [
      {
        name = nightlight_instance.vme_cluster_nodes[1].name
        ip   = nightlight_instance.vme_cluster_nodes[1].primary_ip_address
      }
    ]
    visibility = "private"
  }
  depends_on = [ nightlight_instance.vme ]
}