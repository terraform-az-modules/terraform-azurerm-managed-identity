##-----------------------------------------------------------------------------
## Tagging Module – Applies standard tags to all resources
##-----------------------------------------------------------------------------
module "labels" {
  source          = "terraform-az-modules/tags/azurerm"
  version         = "1.0.2"
  name            = var.custom_name == null ? var.name : var.custom_name
  location        = var.location
  environment     = var.environment
  managedby       = var.managedby
  label_order     = var.label_order
  repository      = var.repository
  deployment_mode = var.deployment_mode
  extra_tags      = var.extra_tags
}

##-----------------------------------------------------------------------------
## Below resource will deploy user assigned managed identity in your azure environment.
##-----------------------------------------------------------------------------
resource "azurerm_user_assigned_identity" "identity" {
  for_each            = local.identity_instances
  name                = var.resource_position_prefix ? format("id-%s", local.name) : format("%s-id", local.name)
  resource_group_name = var.resource_group_name
  location            = var.location
  isolation_scope     = var.isolation_scope

  dynamic "timeouts" {
    for_each = var.timeouts != null ? ["timeouts"] : []
    content {
      create = var.timeouts.create
      read   = var.timeouts.read
      update = var.timeouts.update
      delete = var.timeouts.delete
    }
  }
  tags = module.labels.tags
}

##-----------------------------------------------------------------------------
## Below resource will deploy federated identity credentials for the identity.
## Used for workload identity federation (AKS, GitHub Actions, Azure DevOps or any OIDC issuer).
##-----------------------------------------------------------------------------
resource "azurerm_federated_identity_credential" "federated" {
  for_each                  = local.identity_resolved ? var.federated_identity_credentials : {}
  name                      = each.value.name != null ? each.value.name : format("%s-%s", local.name, each.key)
  user_assigned_identity_id = local.identity_id
  audience                  = each.value.audience
  issuer                    = each.value.issuer
  subject                   = each.value.subject
}

##-----------------------------------------------------------------------------
## Below resource will deploy management lock on the identity.
## To be deployed when the identity must be protected from accidental delete or change.
##-----------------------------------------------------------------------------
resource "azurerm_management_lock" "lock" {
  for_each   = var.resource_lock_enabled ? azurerm_user_assigned_identity.identity : {}
  name       = format("%s-lock", each.value.name)
  scope      = each.value.id
  lock_level = var.lock_level
  notes      = var.lock_notes

  # Lock last: a ReadOnly lock blocks federated credential writes on the identity.
  depends_on = [azurerm_federated_identity_credential.federated]
}
