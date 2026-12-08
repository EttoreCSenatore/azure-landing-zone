terraform {
  required_version = ">= 1.9.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
  }

  # Partial configuration: resource_group_name and storage_account_name come from
  # -backend-config at init time (CI reads them from repository variables).
  backend "azurerm" {
    container_name   = "tfstate"
    key              = "dev/landing-zone.tfstate"
    use_azuread_auth = true # Entra ID data-plane auth: the account has no keys
  }
}

# Credentials come from the environment, never from code:
#   CI    -> ARM_USE_OIDC=true, ARM_CLIENT_ID, ARM_TENANT_ID, ARM_SUBSCRIPTION_ID
#   local -> `az login` and ARM_SUBSCRIPTION_ID
provider "azurerm" {
  features {}

  storage_use_azuread = true
}
