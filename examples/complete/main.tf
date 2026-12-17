##-----------------------------------------------------------------------------
## Complete: identity + federated credentials + custom role + role assignments
##-----------------------------------------------------------------------------
data "azurerm_client_config" "current" {}

locals {
  subscription_scope = "/subscriptions/${data.azurerm_client_config.current.subscription_id}"
}

resource "azurerm_resource_group" "rg" {
  name     = "rg-app-stage"
  location = "canadacentral"
}

module "managed_identity" {
  source = "../.."

  name                = "app"
  environment         = "stage"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  extra_tags = {
    Owner = "platform"
  }

  ## Workload identity federation (fill in real issuer/subject)
  federated_identity_credentials = {
    aks-external-secrets = {
      issuer  = "https://canadacentral.oic.prod-aks.azure.com/00000000-0000-0000-0000-000000000000/00000000-0000-0000-0000-000000000000/"
      subject = "system:serviceaccount:external-secrets:external-secrets"
    }
    github-actions-stage = {
      issuer  = "https://token.actions.githubusercontent.com"
      subject = "repo:my-org/my-repo:environment:stage"
    }
  }

  ## Optional custom role(s) – scoped to the RG here
  role_definitions = {
    rg-reader-restart = {
      scope       = azurerm_resource_group.rg.id
      description = "Read everything in the RG and restart web/function apps."
      actions = [
        "*/read",
        "Microsoft.Web/sites/restart/action",
      ]
    }
  }

  ## Role assignments – principal defaults to this identity
  role_assignments = {
    # built-in role by name
    rg-reader = {
      scope                = azurerm_resource_group.rg.id
      role_definition_name = "Reader"
    }
    # custom role defined above
    rg-restart = {
      scope               = azurerm_resource_group.rg.id
      role_definition_key = "rg-reader-restart"
    }
    # e.g. Key Vault / ACR (uncomment and point at real resources)
    # kv-secrets-user = {
    #   scope                = "/subscriptions/<sub>/resourceGroups/<rg>/providers/Microsoft.KeyVault/vaults/<kv>"
    #   role_definition_name = "Key Vault Secrets User"
    # }
    # acr-pull = {
    #   scope                = "/subscriptions/<sub>/resourceGroups/<rg>/providers/Microsoft.ContainerRegistry/registries/<acr>"
    #   role_definition_name = "AcrPull"
    # }
    # subscription-wide reader
    # sub-reader = {
    #   scope                = local.subscription_scope
    #   role_definition_name = "Reader"
    # }
  }

  resource_lock_enabled = false
}
