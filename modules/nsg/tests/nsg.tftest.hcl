# Unit tests: run with `terraform test` (no Azure account needed; the provider is mocked).
mock_provider "azurerm" {}

variables {
  name                = "nsg-test"
  location            = "brazilsouth"
  resource_group_name = "rg-test"
  rules = [
    {
      name                         = "AllowHttps"
      priority                     = 100
      direction                    = "Inbound"
      access                       = "Allow"
      protocol                     = "Tcp"
      source_address_prefixes      = ["10.1.0.0/22", "10.2.0.0/22"]
      destination_address_prefixes = ["10.0.1.0/24"]
      destination_port_ranges      = ["443"]
    },
  ]
}

run "adds_explicit_baseline_deny_rules" {
  command = plan

  assert {
    condition     = length([for r in azurerm_network_security_group.this.security_rule : r if r.name == "DenyAllInbound" && r.priority == 4096 && r.access == "Deny" && r.direction == "Inbound"]) == 1
    error_message = "DenyAllInbound must exist at priority 4096."
  }

  assert {
    condition     = length([for r in azurerm_network_security_group.this.security_rule : r if r.name == "DenyInternetOutbound" && r.destination_address_prefix == "Internet" && r.direction == "Outbound"]) == 1
    error_message = "DenyInternetOutbound must block egress to the Internet service tag."
  }

  assert {
    condition     = length(azurerm_network_security_group.this.security_rule) == 3
    error_message = "Expected the custom rule plus two baseline rules."
  }
}

run "uses_singular_or_plural_arguments" {
  command = plan

  assert {
    condition     = one([for r in azurerm_network_security_group.this.security_rule : r.destination_port_range if r.name == "AllowHttps"]) == "443"
    error_message = "A single port must use destination_port_range."
  }

  assert {
    condition     = length(one([for r in azurerm_network_security_group.this.security_rule : r.source_address_prefixes if r.name == "AllowHttps"])) == 2
    error_message = "Several sources must use source_address_prefixes."
  }
}

run "baseline_rules_can_be_turned_off" {
  command = plan

  variables {
    deny_all_inbound       = false
    deny_internet_outbound = false
  }

  assert {
    condition     = length(azurerm_network_security_group.this.security_rule) == 1
    error_message = "Only the custom rule should remain."
  }
}

run "no_diagnostics_unless_asked" {
  command = plan

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.this) == 0
    error_message = "Diagnostics must be opt-in."
  }
}

run "diagnostics_when_enabled" {
  command = plan

  variables {
    enable_diagnostics         = true
    log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.OperationalInsights/workspaces/log-test"
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.this) == 1
    error_message = "Diagnostics should be created when enabled."
  }
}

run "rejects_ssh_from_the_internet" {
  command = plan

  variables {
    rules = [
      {
        name                         = "AllowSsh"
        priority                     = 100
        direction                    = "Inbound"
        access                       = "Allow"
        protocol                     = "Tcp"
        source_address_prefixes      = ["Internet"]
        destination_address_prefixes = ["*"]
        destination_port_ranges      = ["22"]
      },
    ]
  }

  expect_failures = [var.rules]
}

run "rejects_duplicate_priorities" {
  command = plan

  variables {
    rules = [
      {
        name                         = "A"
        priority                     = 100
        direction                    = "Inbound"
        access                       = "Allow"
        protocol                     = "Tcp"
        source_address_prefixes      = ["10.0.0.0/24"]
        destination_address_prefixes = ["10.1.0.0/24"]
        destination_port_ranges      = ["443"]
      },
      {
        name                         = "B"
        priority                     = 100
        direction                    = "Inbound"
        access                       = "Allow"
        protocol                     = "Tcp"
        source_address_prefixes      = ["10.0.0.0/24"]
        destination_address_prefixes = ["10.1.0.0/24"]
        destination_port_ranges      = ["8443"]
      },
    ]
  }

  expect_failures = [var.rules]
}

run "rejects_reserved_priority" {
  command = plan

  variables {
    rules = [
      {
        name                         = "TooLate"
        priority                     = 4096
        direction                    = "Inbound"
        access                       = "Allow"
        protocol                     = "Tcp"
        source_address_prefixes      = ["10.0.0.0/24"]
        destination_address_prefixes = ["10.1.0.0/24"]
        destination_port_ranges      = ["443"]
      },
    ]
  }

  expect_failures = [var.rules]
}
