variable "vme_version" {
  description = "HPE VM Essentials version to deploy. Must match a key in local.vme_images."
  type        = string
  default     = "9.1.0"

  validation {
    condition     = contains(["8.1.2", "9.0.0", "9.0.2", "9.1.0"], var.vme_version)
    error_message = "vme_version must be one of: 8.1.2, 9.0.0, 9.0.2, 9.1.0."
  }
}

variable "single_cluster" {
  description = "If true, create a single HVM cluster containing all three VME nodes. If false, create three separate single-node clusters."
  type        = bool
  default     = true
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

variable "ssh_password" {
  description = "Password for SSH access"
  type        = string
}

variable "ssh_username" {
  description = "Username for SSH access"
  type        = string
}