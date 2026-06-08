terraform {
  cloud {
    organization = "alexcrh"
    workspaces {
      name = "azure-workspaces-demo"
    }
  }
}