variable "instance_name" {
  description = "Name of the domain controller instance"
  type        = string
  default     = "dc01"
}

variable "site" {
  description = "Site name for the domain controller"
  type        = string
  default     = "DC1-Ashburn"
}

variable "subnet" {
  description = "Subnet name for the domain controller"
  type        = string
  default     = "dc1-management"
}

variable "lighthouse_url" {
  description = "Lighthouse server URL. The VMs install the agent from it, so it must be reachable from them as well as from Terraform."
  type        = string
  default     = "http://192.168.3.215"
}