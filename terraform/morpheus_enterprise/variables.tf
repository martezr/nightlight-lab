variable "morpheus_version" {
  description = "HPE Morpheus version to deploy. Must match a key in local.morpheus_images."
  type        = string
  default     = "9.0.0"

  validation {
    condition     = contains(["8.1.2", "9.0.0", "9.0.2"], var.morpheus_version)
    error_message = "morpheus_version must be one of: 8.1.2, 9.0.0, 9.0.2."
  }
}
