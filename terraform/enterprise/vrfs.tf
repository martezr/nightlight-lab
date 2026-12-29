# corp: users, applications and VMs. It has no internet access of its own:
# the DCs masquerade it (nat.tf).
resource "nightlight_vrf" "corp" {
  name        = "corp"
  description = "Users, applications and VMs"
}

# pci: card payments, kept apart from everything else, no internet.
resource "nightlight_vrf" "pci" {
  name        = "pci"
  description = "Card payments"
}

# Management stays in the default table, the one the OOB network is
# reachable from.