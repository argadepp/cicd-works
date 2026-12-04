variable "subscription_id" {
  description = "Azure subscription ID. Leave null when Azure CLI context is selected."
  type        = string
  default     = null
}
variable "location" {
  description = "Azure region with the selected VM SKU available."
  type        = string
  default     = "centralindia"
}
variable "resource_group_name" {
  type    = string
  default = "rg-k8s-provisioner-lab"
}
variable "vm_name" {
  type    = string
  default = "vm-k8s-provisioner"
}
variable "vm_size" {
  description = "D16s_v5: 16 vCPUs, 64 GiB RAM, nested virtualization supported."
  type        = string
  default     = "Standard_D16s_v5"
}
variable "os_disk_size_gb" {
  description = "Upstream lab requirement is at least 70 GB."
  type        = number
  default     = 128
}
variable "admin_username" {
  type    = string
  default = "azureuser"
}
variable "ssh_public_key_path" {
  description = "Path to the operator's SSH public key."
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}
variable "allowed_ssh_cidr" {
  description = "Operator public IP/CIDR allowed to SSH, e.g. 203.0.113.10/32."
  type        = string
  validation {
    condition     = can(cidrhost(var.allowed_ssh_cidr, 0))
    error_message = "allowed_ssh_cidr must be a valid IP CIDR."
  }
}
variable "vnet_address_space" {
  type    = list(string)
  default = ["10.42.0.0/16"]
}
variable "subnet_address_prefixes" {
  type    = list(string)
  default = ["10.42.1.0/24"]
}
variable "tags" {
  type = map(string)
  default = {
    workload    = "k8s-provisioner-lab"
    environment = "learning"
    managed_by  = "terraform"
  }
}
