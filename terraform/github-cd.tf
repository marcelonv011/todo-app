resource "azurerm_role_assignment" "github_cd_reader" {
  scope                = azurerm_resource_group.main.id
  role_definition_name = "Reader"
  principal_id         = "df2a1be4-8d0f-4883-befb-e0fd3ccb2181"
  principal_type       = "ServicePrincipal"
}

resource "azurerm_role_assignment" "github_cd_app" {
  scope              = azurerm_linux_virtual_machine.app.id
  role_definition_id = "/subscriptions/${var.subscription_id}/providers/Microsoft.Authorization/roleDefinitions/49985fd4-c550-4473-ac51-05f41525bba7"
  principal_id       = "df2a1be4-8d0f-4883-befb-e0fd3ccb2181"
  principal_type     = "ServicePrincipal"
}
