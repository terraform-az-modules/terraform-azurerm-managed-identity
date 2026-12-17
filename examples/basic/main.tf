##-----------------------------------------------------------------------------
## Basic: a single user assigned identity, no RBAC
##-----------------------------------------------------------------------------
# resource "azurerm_resource_group" "rg" {
#   name     = "rg-app-dev"
#   location = "canadacentral"
# }

module "managed_identity" {
  source = "../.."

  name                = "app"
  environment         = "dev"
  location            = "canadacentral"
  resource_group_name = "rg-app-dev"

  # Subscription policy 'required-tag-res' denies resources without a CreatedBy tag
  extra_tags = {
    CreatedBy = "terraform"
  }
}
