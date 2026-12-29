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

variable "domain_name" {
  description = "Domain name for the domain controller"
  type        = string
  default     = "rmslab.net"
}

variable "domain_netbios" {
  description = "NetBIOS name for the domain controller"
  type    = string
  default = "RMSLAB"
}

variable "lighthouse_url" {
  description = "Lighthouse server URL. The VM installs the agent from it, so it must be reachable from it as well as from Terraform."
  type        = string
  default     = "http://10.0.0.168:8081"
}

variable "lighthouse_cluster_name" {
  description = "Name of the Lighthouse cluster created from the singledomaincontroller template"
  type        = string
  default     = "domaincontroller-nightlight"
}