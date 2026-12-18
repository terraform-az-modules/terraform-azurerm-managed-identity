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