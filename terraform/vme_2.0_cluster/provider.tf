terraform {
  required_providers {
    nightlight = {
      source  = "registry.terraform.io/martezr/nightlight"
      version = "0.1.0"
    }
    hpe = {
      source  = "HPE/hpe"
      version = ">= 2.4.0"
    }
    time = {
      source  = "hashicorp/time"
      version = ">= 0.9.0"
    }
  }
}

provider "nightlight" {
  endpoint = "https://10.0.0.240"
  username = "root"
  password = "nightlight"
  insecure = true

}

provider "hpe" {
  # Provide morpheus block if you want to create morpheus resources
  morpheus {
    url      = "https://${local.vmemanager}"
    username = "rmadmin"
    password = var.ssh_password
    insecure = true
  }
}

locals {
  vmemanager = "10.10.1.243"
}