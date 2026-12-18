##-----------------------------------------------------------------------------
## Identity
##-----------------------------------------------------------------------------
output "id" {
  description = "Resource ID of the identity (created or existing)."
  value       = local.identity_id
}

output "name" {
  description = "Name of the user assigned identity."
  value       = local.identity_name
}

output "principal_id" {
  description = "Object (principal) ID of the identity's service principal. Use this for RBAC."
  value       = local.principal_id

  precondition {
    condition     = !var.enable || var.create_identity || var.existing_identity != null
    error_message = "create_identity is false but existing_identity is not set: pass existing_identity { name, resource_group_name } or set create_identity = true."
  }
}

output "client_id" {
  description = "Client (application) ID of the identity. Use this in workloads (AZURE_CLIENT_ID)."
  value       = local.client_id
}

output "tenant_id" {
  description = "Tenant ID of the identity."
  value       = local.tenant_id
}

output "tags" {
  description = "Tags applied to the identity."
  value       = module.labels.tags
}

##-----------------------------------------------------------------------------
## Federated credentials / RBAC
##-----------------------------------------------------------------------------
output "federated_identity_credentials" {
  description = "Federated identity credentials, keyed like the input map."
  value = { for k, v in azurerm_federated_identity_credential.federated : k => {
    id      = v.id
    name    = v.name
    issuer  = v.issuer
    subject = v.subject
  } }
}

output "role_definitions" {
  description = "Custom role definitions, keyed like the input map."
  value = { for k, v in azurerm_role_definition.role : k => {
    id                          = v.id
    name                        = v.name
    role_definition_id          = v.role_definition_id
    role_definition_resource_id = v.role_definition_resource_id
  } }
}

output "role_assignments" {
  description = "Role assignments, keyed like the input map."
  value = { for k, v in azurerm_role_assignment.assignment : k => {
    id                   = v.id
    scope                = v.scope
    role_definition_name = v.role_definition_name
    principal_id         = v.principal_id
  } }
}
