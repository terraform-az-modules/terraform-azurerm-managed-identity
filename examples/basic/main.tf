##-----------------------------------------------------------------------------
## Basic: a single user assigned identity, no RBAC
##-----------------------------------------------------------------------------
module "resource_group" {
  source      = "terraform-az-modules/resource-group/azurerm"
  version     = "1.0.4"
  name        = "app"
  environment = "dev"
  location    = "canadacentral"
}

module "managed_identity" {
  source = "../.."

  name                = "app"
  environment         = "dev"
  location            = module.resource_group.resource_group_location
  resource_group_name = module.resource_group.resource_group_name
}