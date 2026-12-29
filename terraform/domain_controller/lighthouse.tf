# Lighthouse builds the domain controller once Nightlight has created it,
# using the "singledomaincontroller" cluster template already defined in
# Lighthouse:
#
#   dcbuild  domaincontroller  role=dc  AD DS + DNS, promote to a new forest
#
# The DSRM (safe mode) password isn't a cluster variable; it comes from the
# dsrm_password shared secret in Lighthouse (see the domaincontroller policy).

data "lighthouse_cluster_template" "singledomaincontroller" {
  name = "singledomaincontroller"
}

resource "lighthouse_cluster" "domain_controller" {
  name        = var.lighthouse_cluster_name
  description = "Single domain controller on Nightlight (tftest/terraform/domain_controller)"
  template    = data.lighthouse_cluster_template.singledomaincontroller.name

  variables = {
    domain_name    = var.domain_name
    domain_netbios = var.domain_netbios
  }
}

resource "lighthouse_cluster_run" "domain_controller" {
  cluster = lighthouse_cluster.domain_controller.name

  # Run again when the domain controller is replaced.
  triggers = {
    instance = nightlight_instance.domain_controller.id
  }

  # Nightlight reports the VM ready before the Lighthouse agent inside it has
  # registered (rename + restart + install). A run started before then
  # matches no agents and its stage is marked done without running, so wait
  # for the agent first.
  wait_for_agents = {
    instance_ids = [nightlight_instance.domain_controller.id]
    timeout      = "30m"
  }

  # Installing AD DS and promoting the forest each restart the server.
  timeout = "1h"
}

# Removes dc01's agent and its reports from Lighthouse on destroy (before the
# VM goes), so a rebuild doesn't leave a stale duplicate agent behind.
resource "lighthouse_instance_agent" "domain_controller" {
  instance_id = nightlight_instance.domain_controller.id
}

output "lighthouse_agent" {
  value = lighthouse_instance_agent.domain_controller.agent_id
}

output "cluster_run_status" {
  value = lighthouse_cluster_run.domain_controller.status
}

output "cluster_run_stages" {
  value = lighthouse_cluster_run.domain_controller.stages
}
