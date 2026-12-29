terraform {
  required_providers {
    nightlight = {
      source  = "registry.terraform.io/martezr/nightlight"
      version = "0.1.0"
    }
    vsphere = {
      source  = "vmware/vsphere"
      version = "2.17.1"
    }
    time = {
      source  = "hashicorp/time"
      version = "0.13.1"
    }
  }
}

provider "nightlight" {
  endpoint = "http://10.0.0.240"
  username = "root"
  password = "nightlight"
}


provider "vsphere" {
  user                 = "administrator@vsphere.local"
  password             = var.vsphere_password
  vsphere_server       = "192.168.3.4"
  allow_unverified_ssl = true
  api_timeout          = 10
}