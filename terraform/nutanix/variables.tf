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

variable "cvm_ip_address" {
  description = "IP address for the Nutanix CVM"
  type        = string
  default     = "10.10.1.242"
}

variable "cvm_subnet_mask" {
  description = "Subnet mask for the Nutanix CVM"
  type        = string
  default     = "255.255.255.0"
}

variable "cvm_gateway" {
  description = "Gateway for the Nutanix CVM"
  type        = string
  default     = "10.10.1.1"
}