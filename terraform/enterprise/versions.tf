terraform {
  required_version = ">= 1.5"
  required_providers {
    nightlight = {
      source = "martezr/nightlight"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.12"
    }
  }
}

provider "nightlight" {
  endpoint = var.endpoint
  username = var.username
  password = var.password
  insecure = true
}
