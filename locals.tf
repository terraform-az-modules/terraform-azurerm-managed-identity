##-----------------------------------------------------------------------------
## Locals declaration for determining the identity used by federated
## credentials and role assignments: either the identity created by this
## module or an existing identity looked up by name.
##-----------------------------------------------------------------------------
locals {
  name            = var.custom_name != null ? var.custom_name : module.labels.id
  create_identity = var.enable && var.create_identity
  use_existing    = var.enable && var.create_identity == false && var.existing_identity != null

  # for_each keys for the single-instance resources
  identity_instances = local.create_identity ? toset(["default"]) : toset([])
  existing_instances = local.use_existing ? { existing = var.existing_identity } : {}

  identity_id       = local.create_identity ? azurerm_user_assigned_identity.identity["default"].id : local.use_existing ? data.azurerm_user_assigned_identity.existing["existing"].id : null
  principal_id      = local.create_identity ? azurerm_user_assigned_identity.identity["default"].principal_id : local.use_existing ? data.azurerm_user_assigned_identity.existing["existing"].principal_id : null
  client_id         = local.create_identity ? azurerm_user_assigned_identity.identity["default"].client_id : local.use_existing ? data.azurerm_user_assigned_identity.existing["existing"].client_id : null
  tenant_id         = local.create_identity ? azurerm_user_assigned_identity.identity["default"].tenant_id : local.use_existing ? data.azurerm_user_assigned_identity.existing["existing"].tenant_id : null
  identity_name     = local.create_identity ? azurerm_user_assigned_identity.identity["default"].name : local.use_existing ? data.azurerm_user_assigned_identity.existing["existing"].name : null
  identity_resolved = local.create_identity || local.use_existing
}
