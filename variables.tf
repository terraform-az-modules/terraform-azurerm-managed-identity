##-----------------------------------------------------------------------------
## Labels
##-----------------------------------------------------------------------------
variable "name" {
  type        = string
  default     = ""
  description = "Name  (e.g. `app` or `cluster`)."
}

variable "custom_name" {
  type        = string
  default     = null
  description = "Define your custom name to override default naming convention."
}

variable "environment" {
  type        = string
  default     = ""
  description = "Environment (e.g. `prod`, `dev`, `staging`)."
}

variable "label_order" {
  type        = list(any)
  default     = ["name", "environment", "location"]
  description = "The order of labels used to construct resource names or tags. If not specified, defaults to ['name', 'environment', 'location']."
}

variable "managedby" {
  type        = string
  default     = "terraform-az-modules"
  description = "ManagedBy, eg 'terraform-az-modules'."
}

variable "repository" {
  type        = string
  default     = "https://github.com/terraform-az-modules/terraform-azurerm-managed-identity"
  description = "Terraform current module repo"
}

variable "deployment_mode" {
  type        = string
  default     = "terraform"
  description = "Specifies how the infrastructure/resource is deployed."
}

variable "extra_tags" {
  type        = map(string)
  default     = null
  description = "Variable to pass extra tags."
}

variable "resource_position_prefix" {
  type        = bool
  default     = true
  description = "If true, the resource type keyword is prepended (\"id-core-dev\"); if false, appended (\"core-dev-id\")."
}

##-----------------------------------------------------------------------------
## Managed Identity
##-----------------------------------------------------------------------------
variable "enable" {
  type        = bool
  default     = true
  description = "Flag to control the module creation."
}

variable "create_identity" {
  type        = bool
  default     = true
  description = "Create a new user assigned identity. Set to false and pass 'existing_identity' to attach federated credentials and role assignments to an existing identity."
}

# Required when create_identity = false
variable "existing_identity" {
  type = object({
    name                = string
    resource_group_name = string
  })
  default     = null
  description = "Existing user assigned identity to use when 'create_identity' is false."
}

variable "resource_group_name" {
  type        = string
  default     = null
  description = "The name of the resource group in which to create the managed identity."
}

variable "location" {
  type        = string
  default     = ""
  description = "The location/region where the managed identity is created."
}

variable "isolation_scope" {
  type        = string
  default     = null
  description = "Isolation scope of the identity. Possible value is `Regional`. Leave null for no isolation."

  validation {
    condition     = var.isolation_scope == null || var.isolation_scope == "Regional"
    error_message = "isolation_scope must be null or \"Regional\"."
  }
}

variable "timeouts" {
  type = object({
    create = optional(string, "30m")
    read   = optional(string, "5m")
    update = optional(string, "30m")
    delete = optional(string, "30m")
  })
  default     = null
  description = "Timeouts for the user assigned identity. Null uses the provider defaults."
}

##-----------------------------------------------------------------------------
## Federated Identity Credentials
##-----------------------------------------------------------------------------
variable "federated_identity_credentials" {
  type = map(object({
    name     = optional(string) # defaults to "<labels-id>-<map key>"
    issuer   = string
    subject  = string
    audience = optional(list(string), ["api://AzureADTokenExchange"])
  }))
  default     = {}
  description = <<-EOT
    Federated identity credentials to attach to the identity. Credential name defaults to "<labels-id>-<map key>" unless `name` is set.
    Examples:
      AKS workload identity : issuer = <aks oidc_issuer_url>, subject = "system:serviceaccount:<namespace>:<serviceaccount>"
      GitHub Actions        : issuer = "https://token.actions.githubusercontent.com", subject = "repo:<org>/<repo>:environment:<env>"
      Azure DevOps          : issuer = "https://vstoken.dev.azure.com/<org-id>", subject = "sc://<org>/<project>/<service-connection>"
  EOT
}

##-----------------------------------------------------------------------------
## Custom Role Definitions
##-----------------------------------------------------------------------------
variable "role_definitions" {
  type = map(object({
    name               = optional(string) # defaults to "<labels-id>-<map key>"
    scope              = string
    description        = optional(string)
    role_definition_id = optional(string) # optional GUID; generated if null
    actions            = optional(list(string), [])
    not_actions        = optional(list(string), [])
    data_actions       = optional(list(string), [])
    not_data_actions   = optional(list(string), [])
    assignable_scopes  = optional(list(string), []) # defaults to [scope]
  }))
  default     = {}
  description = "Custom role definitions to create. Reference them from role_assignments via `role_definition_key` (the map key)."
}

##-----------------------------------------------------------------------------
## Role Assignments
##-----------------------------------------------------------------------------
variable "role_assignments" {
  type = map(object({
    scope = string

    # Exactly one of these three must be set
    role_definition_name = optional(string) # built-in or existing role name, e.g. "Key Vault Secrets User"
    role_definition_id   = optional(string) # full role definition resource id
    role_definition_key  = optional(string) # key of a role in var.role_definitions

    principal_id                           = optional(string) # defaults to this identity's principal_id
    principal_type                         = optional(string) # defaults to "ServicePrincipal" when principal_id is null
    name                                   = optional(string) # GUID; generated if null
    description                            = optional(string)
    condition                              = optional(string)
    condition_version                      = optional(string)
    delegated_managed_identity_resource_id = optional(string)
    skip_service_principal_aad_check       = optional(bool) # defaults to true for this identity (avoids replication-lag failures)
  }))
  default     = {}
  description = "Role assignments to create. By default the principal is the managed identity created by this module."

  validation {
    condition = alltrue([
      for k, v in var.role_assignments :
      length(compact([v.role_definition_name, v.role_definition_id, v.role_definition_key])) == 1
    ])
    error_message = "Each role_assignment must set exactly one of role_definition_name, role_definition_id or role_definition_key."
  }

  validation {
    condition = alltrue([
      for k, v in var.role_assignments :
      v.principal_type == null ? true : contains(["User", "Group", "ServicePrincipal"], v.principal_type)
    ])
    error_message = "principal_type must be one of User, Group, ServicePrincipal."
  }
}

##-----------------------------------------------------------------------------
## Management Lock
##-----------------------------------------------------------------------------
variable "resource_lock_enabled" {
  type        = bool
  default     = false
  description = "Create a management lock on the identity."
}

variable "lock_level" {
  type        = string
  default     = "CanNotDelete"
  description = "Lock level: `CanNotDelete` or `ReadOnly`. ReadOnly also freezes federated credentials — remove the lock before changing them."

  validation {
    condition     = contains(["CanNotDelete", "ReadOnly"], var.lock_level)
    error_message = "lock_level must be CanNotDelete or ReadOnly."
  }
}

variable "lock_notes" {
  type        = string
  default     = "This managed identity is locked by Terraform."
  description = "Notes for the management lock."
}
