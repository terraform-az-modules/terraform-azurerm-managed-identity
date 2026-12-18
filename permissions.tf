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