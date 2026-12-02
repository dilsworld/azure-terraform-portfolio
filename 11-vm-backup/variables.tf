# variables.tf

variable "location" {
  type    = string
  default = "uksouth"
}

variable "prefix" {
  type    = string
  default = "bkp"
}

# SCSI-based size with quota on this subscription (DSv5)
variable "vm_size" {
  type    = string
  default = "Standard_D2s_v5"
}

variable "ssh_public_key_path" {
  type    = string
  default = "~/.ssh/id_rsa.pub"
}

# Soft delete keeps deleted backups for 14 days (ransomware protection).
# Set to false ONLY for a quick lab teardown - see README.
variable "soft_delete_enabled" {
  type    = bool
  default = true
}

# LocallyRedundant is cheapest. GeoRedundant enables cross-region restore.
variable "vault_storage_mode" {
  type    = string
  default = "LocallyRedundant"
}
