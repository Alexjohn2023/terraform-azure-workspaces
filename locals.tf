locals {
 vm_size_map = {
    dev  = "Standard_D2s_v3"
    stag = "Standard_D2s_v4"
    prod = "Standard_D2s_v3"
  
  }
  vm_name_map = {
    dev  = "web-dev"
    stag = "web-stag"
    prod = "web-prod"
  }
  rg_name_map = {
    dev  = "rg-terraform-dev"
    stag = "rg-terraform-stag"
    prod = "rg-terraform-prod"
  }

  vm_size = lookup(local.vm_size_map, terraform.workspace, "UNKNOWN_WORKSPACE")
  vm_name = lookup(local.vm_name_map, terraform.workspace, "UNKNOWN_WORKSPACE")
  rg_name = lookup(local.rg_name_map, terraform.workspace, "UNKNOWN_WORKSPACE")
}