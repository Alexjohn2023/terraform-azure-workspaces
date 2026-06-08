# Terraform Workspaces on Azure — Dev, Staging & Production

![Terraform](https://img.shields.io/badge/Terraform-v1.15.5-7B42BC?style=flat&logo=terraform)
![Azure](https://img.shields.io/badge/Microsoft_Azure-0078D4?style=flat&logo=microsoftazure&logoColor=white)
![HCP Terraform](https://img.shields.io/badge/HCP_Terraform-Cloud-7B42BC?style=flat&logo=terraform)
![License](https://img.shields.io/badge/License-MIT-green)

> Deploy dev, staging, and production environments on Azure from **one Terraform codebase** — with remote state in Azure Blob Storage and state management in Terraform Cloud.

---

## 🏗️ Architecture

```
                    ┌─────────────────────┐
                    │   Terraform Cloud    │
                    │   org: alexcrh       │
                    │   Runs remotely      │
                    └──────────┬──────────┘
                               │ ARM credentials
                               ▼
                    ┌─────────────────────┐
                    │   Azure Subscription │
                    │   East US 2          │
                    └──────────┬──────────┘
                               │
          ┌────────────────────┼────────────────────┐
          ▼                    ▼                     ▼
┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐
│  rg-terraform   │  │  rg-terraform   │  │  rg-terraform   │
│      -dev       │  │      -stag      │  │      -prod      │
│                 │  │                 │  │                 │
│  web-dev        │  │  web-stag       │  │  web-prod       │
│  Standard_D2s_v3│  │  Standard_D2s_v4│  │  Standard_D2s_v3│
│  20.65.109.177  │  │  52.247.24.167  │  │  40.75.25.54    │
└─────────────────┘  └─────────────────┘  └─────────────────┘
```

---

## 📁 Project Structure

```
terraform-azure-workspaces/
├── main.tf           # Azure VM + VNet + Subnet + NIC + Public IP
├── locals.tf         # workspace → config lookup maps
├── provider.tf       # azurerm provider configuration
├── variables.tf      # input variables
├── outputs.tf        # VM name, size, IP, workspace after apply
├── backend.tf        # Azure Blob Storage / Terraform Cloud backend
├── dev.tfvars        # dev environment values
├── stag.tfvars       # staging environment values
└── prod.tfvars       # production environment values
```

---

## 🚀 What Was Deployed

| Environment | VM Size | Name | Resource Group | Public IP |
|---|---|---|---|---|
| dev | Standard_D2s_v3 | web-dev | rg-terraform-dev | 20.65.109.177 |
| stag | Standard_D2s_v4 | web-stag | rg-terraform-stag | 52.247.24.167 |
| prod | Standard_D2s_v3 | web-prod | rg-terraform-prod | 40.75.25.54 |

All 3 VMs deployed to **East US 2** · Ubuntu 24.04 LTS · Managed by Terraform

---

## ⚙️ How It Works

The core pattern uses `terraform.workspace` as a routing key:

```hcl
locals {
  vm_size_map = {
    dev  = "Standard_D2s_v3"
    stag = "Standard_D2s_v4"
    prod = "Standard_D2s_v3"
  }

  vm_size = lookup(local.vm_size_map, terraform.workspace, "UNKNOWN_WORKSPACE")
}
```

`terraform.workspace` returns the active workspace name as a string. One lookup map controls every environment — no duplicate code, no config drift.

The `"UNKNOWN_WORKSPACE"` default is intentional — any workspace typo produces an immediate error instead of silently deploying wrong infrastructure.

---

## 🏁 Prerequisites

- [Terraform CLI](https://developer.hashicorp.com/terraform/install) v1.15+
- [Azure CLI](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli) installed and logged in
- [Terraform Cloud account](https://app.terraform.io) (free)
- SSH key pair at `~/.ssh/id_rsa.pub`
- Azure subscription with Contributor access

---

## 📋 Quick Start

### 1. Clone the repo
```bash
git clone https://github.com/Alexjohn2023/terraform-azure-workspaces.git
cd terraform-azure-workspaces
```

### 2. Create Azure Blob Storage backend
```bash
az group create --name rg-terraform-state --location eastus

az storage account create \
  --name <your-unique-name> \
  --resource-group rg-terraform-state \
  --location eastus \
  --sku Standard_LRS

az storage container create \
  --name tfstate \
  --account-name <your-unique-name>
```

### 3. Create Service Principal
```bash
MSYS_NO_PATHCONV=1 az ad sp create-for-rbac \
  --name "terraform-sp" \
  --role Contributor \
  --scopes "/subscriptions/<your-subscription-id>"
```

### 4. Add credentials to Terraform Cloud
In your Terraform Cloud workspace → Variables → add as Environment variables:
```
ARM_CLIENT_ID
ARM_CLIENT_SECRET      ← mark Sensitive
ARM_SUBSCRIPTION_ID
ARM_TENANT_ID
```

### 5. Initialise and deploy
```bash
terraform init

terraform workspace new dev
terraform workspace new stag
terraform workspace new prod

# Deploy dev
terraform workspace select dev
terraform plan -var-file="dev.tfvars" -out="dev.tfplan"
terraform apply "dev.tfplan"

# Deploy stag
terraform workspace select stag
terraform plan -var-file="stag.tfvars" -out="stag.tfplan"
terraform apply "stag.tfplan"

# Deploy prod
terraform workspace select prod
terraform plan -var-file="prod.tfvars" -out="prod.tfplan"
terraform apply "prod.tfplan"
```

---

## 🔄 Migrate to Terraform Cloud

Update `backend.tf` to:
```hcl
terraform {
  cloud {
    organization = "your-org-name"
    workspaces {
      name = "azure-workspaces-demo"
    }
  }
}
```

Then run:
```bash
terraform init
# HCP Terraform has been successfully initialized!
```

> ⚠️ Use `terraform init` only — NOT `terraform init -migrate-state` for HCP Terraform

---

## 🧹 Teardown

```bash
terraform workspace select dev
terraform destroy -var-file="dev.tfvars" -auto-approve

terraform workspace select stag
terraform destroy -var-file="stag.tfvars" -auto-approve

terraform workspace select prod
terraform destroy -var-file="prod.tfvars" -auto-approve

az group delete --name rg-terraform-state --yes --no-wait
```

---

## 🐛 Real Errors & Fixes

| Error | Cause | Fix |
|---|---|---|
| `MissingSubscription` | Git Bash path conversion | Use `MSYS_NO_PATHCONV=1` |
| `IPv4BasicSkuPublicIpCountLimitReached` | Basic SKU not allowed | Use `sku = "Standard"` + `allocation_method = "Static"` |
| `SkuNotAvailable` | VM size capacity restrictions | Query with `az vm list-sizes --location eastus2` |
| `NicReservedForAnotherVm` | NIC locked 180s after failed deploy | Wait 3 mins then re-plan |
| `Saved plan is stale` | State changed after plan saved | Always re-run `terraform plan` after destroy |
| `-migrate-state not applicable` | Wrong flag for HCP Terraform | Use `terraform init` only |

---

## 📊 Backend Comparison

| Feature | Azure Blob | Terraform Cloud |
|---|---|---|
| State Storage | Azure Blob | HCP Terraform |
| State Locking | Built-in | Built-in |
| Web UI | ❌ | ✅ |
| Run History | ❌ | ✅ |
| Team Access | RBAC | Native |
| Cost | Pay per use | Free ≤500 hrs/mo |

---

## 📖 Full Article

Read the complete walkthrough on Medium:
[Terraform Workspaces on Azure — Dev, Staging & Production](https://medium.com/@alex2020global/terraform-workspaces-on-azure-dev-staging-production-c5e5b839d740)

---

## 👤 Author

**Alexander Njoku** — Cloud & DevOps Engineer | Raleigh, NC

- 🌍 Portfolio: [zandersworldview.com](https://zandersworldview.com)
- 💼 LinkedIn: [linkedin.com/in/alexander-njoku-62040a194](https://linkedin.com/in/alexander-njoku-62040a194)
- ✍️ Medium: [medium.com/@alex2020global](https://medium.com/@alex2020global)
- 💻 GitHub: [github.com/Alexjohn2023](https://github.com/Alexjohn2023)