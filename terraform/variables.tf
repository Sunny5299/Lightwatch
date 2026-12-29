variable "resource_group_name" {
  type    = string
  default = "RG-Birlasoft27"
}

variable "vm_name" {
  type    = string
  default = "Sunny-LightWatch"
}

variable "vm_size" {
  type    = string
  default = "Standard_B2ls_v2"
}

variable "admin_username" {
  type    = string
  default = "azureuser"
}

variable "allowed_ssh_ip" {
  type = string
}
