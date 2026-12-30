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

variable "ssh_password" {
  description = "Password for SSH access"
  type        = string
}

variable "ssh_username" {
  description = "Username for SSH access"
  type        = string
}