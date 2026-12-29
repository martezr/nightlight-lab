variable "endpoint" {
  description = "Nightlight Cloud API, e.g. http://192.168.1.10."
  type        = string
}

variable "username" {
  type    = string
  default = "root"
}

variable "password" {
  type      = string
  sensitive = true
}

# The NAT rules for the public web VIP and the partner SFTP server point at
# instances, which this example does not build. Set these to the instance IDs
# once they exist; while they are empty the rules are left out.
variable "web_vip_instance_id" {
  description = "Instance on DC1's web network that holds the public web VIP (10.10.10.20)."
  type        = string
  default     = ""
}

variable "sftp_instance_id" {
  description = "Partner SFTP server on DC2's web network (10.20.10.15)."
  type        = string
  default     = ""
}

variable "deploy_test_instances" {
  description = "Deploy a 1 vCPU / 256 MB CirrOS instance on every subnet (see test_instances.tf)."
  type        = bool
  default     = false
}
