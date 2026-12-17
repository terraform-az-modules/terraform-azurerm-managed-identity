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
## Below data source will read an existing user assigned managed identity.
## Used when 'create_identity' is false and 'existing_identity' is set, so that
## federated credentials and role assignments can be attached to it.
##-----------------------------------------------------------------------------
data "azurerm_user_assigned_identity" "existing" {
  for_each            = local.existing_instances
  name                = each.value.name
  resource_group_name = each.value.resource_group_name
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
## Below resource will deploy custom role definitions.
## To be deployed when a built-in role does not fit; reference it from 'role_assignments' with 'role_definition_key'.
##-----------------------------------------------------------------------------
resource "azurerm_role_definition" "role" {
  for_each           = var.enable ? var.role_definitions : {}
  name               = each.value.name != null ? each.value.name : format("%s-%s", local.name, each.key)
  role_definition_id = each.value.role_definition_id
  scope              = each.value.scope
  description        = each.value.description
  assignable_scopes  = length(each.value.assignable_scopes) > 0 ? each.value.assignable_scopes : [each.value.scope]

  dynamic "permissions" {
    for_each = length(concat(each.value.actions, each.value.not_actions, each.value.data_actions, each.value.not_data_actions)) > 0 ? ["permissions"] : []
    content {
      actions          = each.value.actions
      not_actions      = each.value.not_actions
      data_actions     = each.value.data_actions
      not_data_actions = each.value.not_data_actions
    }
  }
}

##-----------------------------------------------------------------------------
## Below resource will deploy role assignments.
## Role can be a built-in role (by name or id) or a custom role created above (by 'role_definition_key').
## Principal defaults to this identity; set 'principal_id' to assign the role to any other principal.
##-----------------------------------------------------------------------------
resource "azurerm_role_assignment" "assignment" {
  for_each                               = var.enable ? var.role_assignments : {}
  scope                                  = each.value.scope
  principal_id                           = each.value.principal_id != null ? each.value.principal_id : local.principal_id
  principal_type                         = each.value.principal_type != null ? each.value.principal_type : each.value.principal_id == null ? "ServicePrincipal" : null
  role_definition_name                   = each.value.role_definition_name
  role_definition_id                     = each.value.role_definition_key != null ? azurerm_role_definition.role[each.value.role_definition_key].role_definition_resource_id : each.value.role_definition_id
  name                                   = each.value.name
  description                            = each.value.description
  condition                              = each.value.condition
  condition_version                      = each.value.condition_version
  delegated_managed_identity_resource_id = each.value.delegated_managed_identity_resource_id
  skip_service_principal_aad_check       = each.value.skip_service_principal_aad_check != null ? each.value.skip_service_principal_aad_check : each.value.principal_id == null ? true : null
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
}
