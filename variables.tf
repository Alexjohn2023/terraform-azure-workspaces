variable "location" {
  description = "Azure region"
  type        = string
  default     = "eastus"
}

variable "admin_username" {
  description = "VM admin username"
  type        = string
  default     = "azureuser"
}