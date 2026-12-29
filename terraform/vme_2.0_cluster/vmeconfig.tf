resource "hpe_morpheus_group" "rmslab" {
  name       = "rmslab"
  code       = "rmslab"
  location   = "lab"
  depends_on = [nightlight_instance_boot_commands.autoinstall, terraform_data.vme_bootstrap]
}

resource "hpe_morpheus_cloud" "example" {
  name            = "vmecloud"
  tenant_id       = 1
  group_id        = hpe_morpheus_group.rmslab.id
  cloud_type_code = "standard"
  enabled         = true
  location        = "us-east-1"
  #  visibility = "public"
  backup_provider_ids      = [1]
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
  depends_on = [nightlight_instance_boot_commands.autoinstall, terraform_data.vme_bootstrap]
}

data "hpe_morpheus_cluster_layout" "hvmcluster" {
  //  name = "HVM 1.3 Cluster on HVM/Ubuntu 24.04"
  name       = "HVM 2.0 Cluster on HVM/Ubuntu 26.04"
  depends_on = [nightlight_instance_boot_commands.autoinstall, terraform_data.vme_bootstrap]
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
    ssh_username             = "mreed"
    ssh_password_wo          = "Password123#"
    management_net_interface = "ens1"

    ssh_hosts  = local.vme_nodes
    visibility = "private"
  }
  depends_on = [nightlight_instance_boot_commands.autoinstall, terraform_data.vme_bootstrap]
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
    ssh_username             = "mreed"
    ssh_password_wo          = "Password123#"
    management_net_interface = "ens1"

    ssh_hosts = [
      {
        name = "vme01"
        ip   = nightlight_instance.vme.primary_ip_address
      }
    ]
    visibility = "private"
  }
  depends_on = [nightlight_instance_boot_commands.autoinstall, terraform_data.vme_bootstrap]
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
    ssh_username             = "mreed"
    ssh_password_wo          = "Password123#"
    management_net_interface = "ens1"

    ssh_hosts = [
      {
        name = nightlight_instance.vme_cluster_nodes[0].name
        ip   = nightlight_instance.vme_cluster_nodes[0].primary_ip_address
      }
    ]
    visibility = "private"
  }
  depends_on = [nightlight_instance_boot_commands.autoinstall, terraform_data.vme_bootstrap]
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
    ssh_username             = "mreed"
    ssh_password_wo          = "Password123#"
    management_net_interface = "ens1"

    ssh_hosts = [
      {
        name = nightlight_instance.vme_cluster_nodes[1].name
        ip   = nightlight_instance.vme_cluster_nodes[1].primary_ip_address
      }
    ]
    visibility = "private"
  }
  depends_on = [nightlight_instance_boot_commands.autoinstall, terraform_data.vme_bootstrap]
}


data "hpe_morpheus_cluster" "hvm" {
  name       = "vmecluster"
  depends_on = [hpe_morpheus_cluster.example_hvm]
}

data "hpe_morpheus_network_server" "hvm" {
  name = "${hpe_morpheus_cluster.example_hvm[0].name} HVM Network Server"
}

data "hpe_morpheus_cluster_available_nics" "nics" {
  cluster_id = hpe_morpheus_cluster.example_hvm[0].id
}

data "hpe_morpheus_option_source_value" "vs1" {
  source       = "hvm-vswitch-or-router"
  service_type = "com.hpe.morpheus.hvm"
  cloud_id     = hpe_morpheus_cloud.example.id
  name         = hpe_morpheus_virtual_switch.vs1.name
  parameters = {
    "network.zonePool.id" = tostring(data.hpe_morpheus_cluster.hvm.permissions.resource_pool.id)
  }
}

# Give the cluster hosts time to finish converging (agent/OVS) after the
# cluster reports complete; creating vs1 immediately can fail on a host.
resource "time_sleep" "cluster_settle" {
  depends_on      = [hpe_morpheus_cluster.example_hvm]
  create_duration = "90s"
}

resource "hpe_morpheus_virtual_switch" "vs1" {
  depends_on = [time_sleep.cluster_settle]

  cluster_id = hpe_morpheus_cluster.example_hvm[0].id
  name       = "vs1"
  mtu        = 1500

  uplinks = [
    for host in data.hpe_morpheus_cluster_available_nics.nics.available_nics : {
      server_id = host.server_id
      nic1      = "enp2s0"
    }
  ]

  segments = {
    vm = {
      traffic_type = "vm"
    }
  }
}

resource "hpe_morpheus_network_pool" "computevlan100_pool" {
  name           = "Compute VLAN 100 Pool"
  type_code      = "morpheus"
  subnet_address = "192.168.100.0"
  netmask        = "255.255.255.0"
  gateway        = "192.168.100.1"
  dns_domain     = "rmslab.net"

  # Every range of the pool, in the order you want them listed. Each range is
  # edited in place (by its id) when its addresses change.
  ip_address_ranges = [
    {
      starting_address = "192.168.100.10"
      ending_address   = "192.168.100.50"
    }
  ]
  depends_on = [nightlight_instance_boot_commands.autoinstall, terraform_data.vme_bootstrap]
}

resource "hpe_morpheus_network" "vm" {
  name                       = "computevlan100"
  active                     = true
  allow_static_override      = true
  dhcp_server_ipv6           = false
  ipv6enabled                = false
  appliance_url_proxy_bypass = true
  assign_public_ip           = false
  ipv4enabled                = true
  pool_id                    = hpe_morpheus_network_pool.computevlan100_pool.id
  display_name               = "Compute VLAN 100"
  description                = "VLAN 100 for VME cluster compute traffic"
  cloud_id                   = hpe_morpheus_cloud.example.id
  group_id                   = hpe_morpheus_group.rmslab.id
  type_code                  = "ovsPortGroup"
  switch_id                  = data.hpe_morpheus_option_source_value.vs1.value
  zone_pool_id               = data.hpe_morpheus_cluster.hvm.permissions.resource_pool.id
  network_server_id          = data.hpe_morpheus_network_server.hvm.id
  vlan_id                    = 100
  cidr                       = "192.168.100.0/24"
  visibility                 = "private"
  tenant_ids                 = [1]
  dhcp_server                = false
  dns_primary                = "4.2.2.2"
  gateway                    = "192.168.100.1"
}

resource "hpe_morpheus_network" "compute_vlan110" {
  name                       = "computevlan110"
  active                     = true
  allow_static_override      = false
  dhcp_server_ipv6           = false
  ipv6enabled                = false
  appliance_url_proxy_bypass = true
  assign_public_ip           = false
  ipv4enabled                = true
  display_name               = "Compute VLAN 110"
  description                = "VLAN 110 for VME cluster compute traffic"
  cloud_id                   = hpe_morpheus_cloud.example.id
  group_id                   = hpe_morpheus_group.rmslab.id
  type_code                  = "ovsPortGroup"
  switch_id                  = data.hpe_morpheus_option_source_value.vs1.value
  zone_pool_id               = data.hpe_morpheus_cluster.hvm.permissions.resource_pool.id
  network_server_id          = data.hpe_morpheus_network_server.hvm.id
  vlan_id                    = 110
  cidr                       = "192.168.110.0/24"
  visibility                 = "private"
  tenant_ids                 = [1]
  dhcp_server                = false
  dns_primary                = "4.2.2.2"
  gateway                    = "192.168.110.1"
}

resource "hpe_morpheus_network" "compute_vlan120" {
  name                       = "computevlan120"
  active                     = true
  allow_static_override      = false
  dhcp_server_ipv6           = false
  ipv6enabled                = false
  appliance_url_proxy_bypass = true
  assign_public_ip           = false
  ipv4enabled                = true
  display_name               = "Compute VLAN 120"
  description                = "VLAN 120 for VME cluster compute traffic"
  cloud_id                   = hpe_morpheus_cloud.example.id
  group_id                   = hpe_morpheus_group.rmslab.id
  type_code                  = "ovsPortGroup"
  switch_id                  = data.hpe_morpheus_option_source_value.vs1.value
  zone_pool_id               = data.hpe_morpheus_cluster.hvm.permissions.resource_pool.id
  network_server_id          = data.hpe_morpheus_network_server.hvm.id
  vlan_id                    = 120
  cidr                       = "192.168.120.0/24"
  visibility                 = "private"
  tenant_ids                 = [1]
  dhcp_server                = false
  dns_primary                = "4.2.2.2"
  gateway                    = "192.168.120.1"
}

locals {
  # Each node's static address on each dc1-storage fabric path, as reserved by
  # nightlight_storage_network_attachment.vme_storage (instance.tf). Keyed by
  # node name, e.g. { vme01 = "10.10.201.3", ... }.
  iscsi_ips_fabric_a = {
    for name, att in nightlight_storage_network_attachment.vme_storage :
    name => one([for nic in att.interfaces : nic.ip_address if nic.path == "fabric-a"])
  }
  iscsi_ips_fabric_b = {
    for name, att in nightlight_storage_network_attachment.vme_storage :
    name => one([for nic in att.interfaces : nic.ip_address if nic.path == "fabric-b"])
  }
}

resource "hpe_morpheus_virtual_switch" "vs2" {
  depends_on = [hpe_morpheus_virtual_switch.vs1]
  cluster_id = hpe_morpheus_cluster.example_hvm[0].id
  name       = "vs2"
  mtu        = 9000
  base_type  = "iscsi"
  uplinks = [
    for host in data.hpe_morpheus_cluster_available_nics.nics.available_nics : {
      server_id = host.server_id
      nic1      = "enp7s0"
    }
  ]

  segments = {
    iscsi = {
      traffic_type = "data-iscsi"
      // vlan_id      = 0
      netmask = "255.255.255.0"
      host_ips = [
        for host in data.hpe_morpheus_cluster_available_nics.nics.available_nics : {
          server_id = host.server_id
          ip        = local.iscsi_ips_fabric_a[host.server_name]
        }
      ]
    }
  }
}

resource "hpe_morpheus_network" "iscsi_fabric_a" {
  name              = "iscsidatanetwork_fabricA"
  display_name      = "iSCSI Data Network Fabric A"
  description       = "iSCSI data network for VME cluster"
  active            = true
  cidr              = "10.10.201.0/24"
  cloud_id          = hpe_morpheus_cloud.example.id
  group_id          = hpe_morpheus_group.rmslab.id
  type_code         = "hvmPortGroupDataNetwork"
  zone_pool_id      = data.hpe_morpheus_cluster.hvm.permissions.resource_pool.id
  network_server_id = data.hpe_morpheus_network_server.hvm.id
  visibility        = "private"
  tenant_ids        = [1]

  config_hvm_data = {
    cluster_network_layout    = "VSWITCH"
    virtual_switch_segment_id = hpe_morpheus_virtual_switch.vs2.segments["iscsi"].id
  }
}

resource "hpe_morpheus_virtual_switch" "vs3" {
  depends_on = [hpe_morpheus_virtual_switch.vs2]
  cluster_id = hpe_morpheus_cluster.example_hvm[0].id
  name       = "vs3"
  mtu        = 9000
  base_type  = "iscsi"
  uplinks = [
    for host in data.hpe_morpheus_cluster_available_nics.nics.available_nics : {
      server_id = host.server_id
      nic1      = "enp8s0"
    }
  ]

  segments = {
    iscsi = {
      traffic_type = "data-iscsi"
      // vlan_id      = 0
      netmask = "255.255.255.0"
      host_ips = [
        for host in data.hpe_morpheus_cluster_available_nics.nics.available_nics : {
          server_id = host.server_id
          ip        = local.iscsi_ips_fabric_b[host.server_name]
        }
      ]
    }
  }
}

resource "hpe_morpheus_network" "iscsi_fabric_b" {
  name              = "iscsidatanetwork_fabricB"
  display_name      = "iSCSI Data Network Fabric B"
  description       = "iSCSI data network for VME cluster"
  active            = true
  cidr              = "10.10.202.0/24"
  cloud_id          = hpe_morpheus_cloud.example.id
  group_id          = hpe_morpheus_group.rmslab.id
  type_code         = "hvmPortGroupDataNetwork"
  zone_pool_id      = data.hpe_morpheus_cluster.hvm.permissions.resource_pool.id
  network_server_id = data.hpe_morpheus_network_server.hvm.id
  visibility        = "private"
  tenant_ids        = [1]

  config_hvm_data = {
    cluster_network_layout    = "VSWITCH"
    virtual_switch_segment_id = hpe_morpheus_virtual_switch.vs3.segments["iscsi"].id
  }
}

resource "hpe_morpheus_task_shell_script" "iscsi_setup" {
  name                = "ISCSI Setup"
  code                = "iscsi_setup"
  source_type         = "local"
  script_content      = file("${path.module}/iscsisetup.sh")
  sudo                = true
  retryable           = true
  retry_count         = 1
  retry_delay_seconds = 10
  allow_custom_config = true
  depends_on          = [nightlight_instance_boot_commands.autoinstall, terraform_data.vme_bootstrap]
}

resource "hpe_morpheus_datastore" "nfs" {
  name = "vmenfs"
  datastore_type = {
    code = "libvirt-netfs-nfs"
  }

  associated_resource_type = "Cluster"
  associated_resource_id   = hpe_morpheus_cluster.example_hvm[0].id
  config_nfs = {
    source_dir_path = "/storage/pool-a/vmstore"
    source_hostname = "10.10.1.100"
  }
}