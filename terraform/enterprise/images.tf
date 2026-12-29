# resource "nightlight_image" "ubuntu26" {
#   name             = "Ubuntu 26.04 LTS"
#   description      = "Ubuntu 26.04 LTS"
#   operating_system = "Ubuntu 26.04 LTS"
#   source_type      = "url"
#   source_url       = "https://cloud-images.ubuntu.com/releases/26.04/release/ubuntu-26.04-server-cloudimg-amd64.img"
#   format           = "raw"
#   file_name        = "ubuntu-26.04-server-cloudimg-amd64.img"
#   datastore_id     = "defaultdatastore"
# }

# resource "nightlight_image" "ubuntu24" {
#   name             = "Ubuntu 24.04 LTS"
#   description      = "Ubuntu 24.04 LTS"
#   operating_system = "Ubuntu 24.04 LTS"
#   source_type      = "url"
#   source_url       = "https://cloud-images.ubuntu.com/releases/24.04/release/ubuntu-24.04-server-cloudimg-amd64.img"
#   format           = "raw"
#   file_name        = "ubuntu-24.04-server-cloudimg-amd64.img"
#   datastore_id     = "defaultdatastore"
# }

# resource "nightlight_image" "ubuntu22" {
#   name             = "Ubuntu 22.04 LTS"
#   description      = "Ubuntu 22.04 LTS"
#   operating_system = "Ubuntu 22.04 LTS"
#   source_type      = "url"
#   source_url       = "https://cloud-images.ubuntu.com/releases/22.04/release/ubuntu-22.04-server-cloudimg-amd64.img"
#   format           = "raw"
#   file_name        = "ubuntu-22.04-server-cloudimg-amd64.img"
#   datastore_id     = "defaultdatastore"
# }

# resource "nightlight_image" "rocky9" {
#   name             = "Rocky Linux 9"
#   description      = "Rocky Linux 9"
#   operating_system = "Rocky Linux 9"
#   source_type      = "url"
#   source_url       = "https://dl.rockylinux.org/pub/rocky/9/images/x86_64/Rocky-9-GenericCloud-Base.latest.x86_64.qcow2"
#   format           = "qcow2"
#   file_name        = "Rocky-9-GenericCloud-Base.latest.x86_64.qcow2"
#   datastore_id     = "defaultdatastore"
# }

# resource "nightlight_image" "centos6" {
#   name             = "CentOS 6"
#   description      = "CentOS 6"
#   operating_system = "CentOS 6"
#   source_type      = "url"
#   source_url       = "https://cloud.centos.org/centos/6/images/CentOS-6-x86_64-GenericCloud.qcow2"
#   format           = "qcow2"
#   file_name        = "CentOS-6-x86_64-GenericCloud.qcow2"
#   datastore_id     = "defaultdatastore"
# }

# resource "nightlight_image" "centos7" {
#   name             = "CentOS 7"
#   description      = "CentOS 7"
#   operating_system = "CentOS 7"
#   source_type      = "url"
#   source_url       = "https://cloud.centos.org/centos/7/images/CentOS-7-x86_64-GenericCloud.qcow2"
#   format           = "qcow2"
#   file_name        = "CentOS-7-x86_64-GenericCloud.qcow2"
#   datastore_id     = "defaultdatastore"
# }

# resource "nightlight_image" "oraclelinux8" {
#   name             = "Oracle Linux 8"
#   description      = "Oracle Linux 8 Cloud Image"
#   operating_system = "Oracle Linux 8"
#   source_type      = "url"
#   source_url       = "https://yum.oracle.com/templates/OracleLinux/OL8/u10/x86_64/OL8U10_x86_64-kvm-b287.qcow2"
#   format           = "qcow2"
#   file_name        = "OL8U10_x86_64-kvm-b287.qcow2"
#   datastore_id     = "defaultdatastore"
# }

resource "nightlight_content_library" "base_images" {
  name             = "base-images"
  description      = "Base images for provisioning"
  lighthouse_url   = "http://10.0.0.168:8081"
  datastore_id     = "defaultdatastore"
  lighthouse_token = "dbe3cda7-a353-4dac-92d0-4267ff7ce971"
  sync_interval    = "manual"
}