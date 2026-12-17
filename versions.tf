##-----------------------------------------------------------------------------
## Versions
##-----------------------------------------------------------------------------
terraform {
  required_version = ">= 1.6.6"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.65.0" # isolation_scope + federated user_assigned_identity_id need >= 4.65
    }
  }
}
