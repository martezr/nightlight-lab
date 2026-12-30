# Lighthouse configures the Hyper-V nodes once Nightlight has created them,
# using the "hyperv" cluster template already defined in Lighthouse:
#
#   joindomain      domainmember   base=windows                      join the AD domain
#   installhyperv   hyperv         role=hyperv                       Hyper-V, Failover Clustering, VM switch
#   prestage_cno    hypervcno      role=dc                           pre-stage the cluster object in AD
#   create_cluster  hypervcluster  role=hyperv, cluster_primary=true New-Cluster from node 1
#
# The domain controller (../domain_controller, agent tagged role=dc) must
# already be running and registered with Lighthouse, and the nodes' DNS must
# resolve the domain.

variable "lighthouse_url" {
  description = "Lighthouse server URL. The VMs install the agent from it, so it must be reachable from them as well as from Terraform."
  type        = string
  default     = "http://10.0.0.168:8081"
}

variable "lighthouse_cluster_name" {
  description = "Name of the Lighthouse cluster created from the hyperv template"
  type        = string
  default     = "hyperv-nightlight"
}

variable "failover_cluster_name" {
  description = "Failover cluster network name (15 characters max)"
  type        = string
  default     = "hypercluster01"
}

variable "failover_cluster_ip" {
  description = "Unused static IP on the nodes' subnet for the failover cluster"
  type        = string
  default     = "192.168.129.10"
}

variable "domain_name" {
  type    = string
  default = "rmslab.net"
}

variable "domain_netbios" {
  type    = string
  default = "RMSLAB"
}

variable "hyperv_setup" {
  description = <<-EOT
    How much the Lighthouse policies configure. "basic": roles and features,
    the storage NIC addresses, the VM switch, and the cluster itself. "full":
    basic plus iSCSI sessions, storage cluster networks, and the shared disks
    as Cluster Shared Volumes.
  EOT
  type        = string
  default     = "basic"

  validation {
    condition     = contains(["basic", "full"], var.hyperv_setup)
    error_message = "hyperv_setup must be \"basic\" or \"full\"."
  }
}

data "lighthouse_cluster_template" "hyperv" {
  name = "hyperv"
}

# No scope: the prestage_cno stage runs on the domain controller, whose agent
# only carries role=dc. Scoping the cluster (e.g. env=lab) would also require
# that tag on the DC's agent.
resource "lighthouse_cluster" "hyperv" {
  name        = var.lighthouse_cluster_name
  description = "Hyper-V failover cluster on Nightlight (tftest/terraform/hyperv_cluster)"
  template    = data.lighthouse_cluster_template.hyperv.name

  variables = {
    cluster_name   = var.failover_cluster_name
    cluster_ip     = var.failover_cluster_ip
    domain_name    = var.domain_name
    domain_netbios = var.domain_netbios
    hyperv_setup   = var.hyperv_setup

    # Storage fabric settings for the full setup (see storage.tf).
    san_interfaces = local.san_interfaces
    iscsi_portals  = join(",", local.san_iscsi_portals)
    san_mtu        = tostring(data.nightlight_storage_network.san.mtu)
  }
}

resource "lighthouse_cluster_run" "hyperv" {
  cluster = lighthouse_cluster.hyperv.name

  # Run again when nodes are added or replaced.
  triggers = {
    nodes = join(",", nightlight_instance.hyperv[*].id)
  }

  # Nightlight reports the VMs ready before the Lighthouse agent inside them
  # has registered (rename + restart + install). A run started before then
  # matches no agents and Lighthouse marks those stages done without running
  # them, so wait for every node's agent first.
  wait_for_agents = {
    instance_ids = nightlight_instance.hyperv[*].id
    timeout      = "30m"
  }

  # Domain join and Hyper-V each reboot the nodes.
  timeout = "2h"

  # Hot-add the storage NICs before the run starts rebooting the nodes.
  depends_on = [nightlight_storage_network_attachment.hyperv_san]
}

# Removes each node's agent and its reports from Lighthouse on destroy
# (before the VM goes), so rebuilt nodes don't leave stale duplicate agents.
resource "lighthouse_instance_agent" "hyperv" {
  count       = var.instance_count
  instance_id = nightlight_instance.hyperv[count.index].id
}

output "lighthouse_agents" {
  value = { for i, a in lighthouse_instance_agent.hyperv : nightlight_instance.hyperv[i].name => a.agent_id }
}

output "cluster_run_status" {
  value = lighthouse_cluster_run.hyperv.status
}

output "cluster_run_stages" {
  value = lighthouse_cluster_run.hyperv.stages
}
