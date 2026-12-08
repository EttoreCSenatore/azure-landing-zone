variable "name" {
  description = "Name stem, e.g. alz-dev-brs-hub."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "resource_group_name" {
  description = "Connectivity resource group."
  type        = string
}

variable "address_space" {
  description = "Address space of the hub VNet."
  type        = list(string)

  validation {
    condition     = alltrue([for c in var.address_space : can(cidrhost(c, 0))])
    error_message = "Every address_space entry must be a valid CIDR."
  }
}

variable "subnets" {
  description = "Hub subnets with their NSG rules. Every subnet gets its own NSG."
  type = map(object({
    address_prefixes       = list(string)
    deny_internet_outbound = optional(bool, true)
    nsg_rules = optional(list(object({
      name                         = string
      description                  = optional(string, "")
      priority                     = number
      direction                    = string
      access                       = string
      protocol                     = string
      source_address_prefixes      = list(string)
      destination_address_prefixes = list(string)
      destination_port_ranges      = list(string)
    })), [])
  }))

  validation {
    condition     = !anytrue([for k, _ in var.subnets : contains(["GatewaySubnet", "AzureFirewallSubnet", "AzureBastionSubnet"], k)])
    error_message = "Gateway, firewall and Bastion subnets need special NSG handling; add them in a dedicated module."
  }
}

variable "private_dns_zones" {
  description = "Private DNS zones for Private Link, hosted in the hub."
  type        = list(string)
  default     = ["privatelink.blob.core.windows.net"]
}

variable "enable_diagnostics" {
  description = "Send NSG logs to Log Analytics."
  type        = bool
  default     = false
}

variable "log_analytics_workspace_id" {
  description = "Workspace for NSG diagnostics."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags for every resource."
  type        = map(string)
  default     = {}
}
