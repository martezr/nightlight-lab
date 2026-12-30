terraform {
  # The lighthouse provider's run/wait logic needs Terraform 1.14 or later.
  required_version = ">= 1.14"

  required_providers {
    nightlight = {
      source  = "registry.terraform.io/martezr/nightlight"
      version = "0.1.0"
    }
//    lighthouse = {
//      source  = "registry.terraform.io/martezr/lighthouse"
//     version = "0.1.0"
//    }
  }
}

provider "nightlight" {
  endpoint = "https://10.0.0.240"
  username = "root"
  password = "nightlight"
}

# # Authenticates with LIGHTHOUSE_TOKEN (Administration → API Tokens), or with
# # LIGHTHOUSE_USERNAME / LIGHTHOUSE_PASSWORD.
# provider "lighthouse" {
#   endpoint = var.lighthouse_url
#   username = "admin"
#   password = "lighthouse"
# }