variable "prefix" {
  description = "Short prefix for resource names."
  type        = string
  default     = "alz"
}

variable "environment" {
  description = "Environment name (dev, prod...)."
  type        = string

  validation {
    condition     = can(regex("^[a-z]{2,5}$", var.environment))
    error_message = "environment must be 2-5 lowercase letters."
  }
}

variable "location" {
  description = "Azure region for every resource."
  type        = string
  default     = "brazilsouth"
}

variable "location_short" {
  description = "Short region code used in names."
  type        = string
  default     = "brs"
}

variable "hub" {
  description = "Hub VNet layout."
  type = object({
    address_space     = list(string)
    private_dns_zones = optional(list(string), ["privatelink.blob.core.windows.net"])
    subnets = map(object({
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
  })
}

variable "spokes" {
  description = "Spoke VNets, keyed by workload name. Each one is peered to the hub."
  type = map(object({
    address_space = list(string)
    subnets = map(object({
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
  }))
}

variable "private_storage_spoke" {
  description = "Spoke whose resource group owns the private storage account."
  type        = string
  default     = "data"
}

variable "log_retention_days" {
  description = "Log Analytics retention."
  type        = number
  default     = 30
}

variable "required_tag" {
  description = "Tag every resource group must carry (enforced by Azure Policy)."
  type        = string
  default     = "environment"
}

variable "tags" {
  description = "Extra tags merged into every resource."
  type        = map(string)
  default     = {}
}
