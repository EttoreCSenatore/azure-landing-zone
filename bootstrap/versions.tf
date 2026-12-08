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

  # The bootstrap creates the remote backend, so it starts with local state.
  # After the first apply you can move its state into the new storage account:
  # see docs/bootstrap.md ("Migrating the bootstrap state").
}

provider "azurerm" {
  features {}

  # Shared keys are disabled on the state account: talk to Blob storage with Entra ID.
  storage_use_azuread = true
}
