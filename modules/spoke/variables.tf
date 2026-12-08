variable "name" {
  description = "Name stem, e.g. alz-dev-brs-app."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group of the spoke."
  type        = string
}

variable "address_space" {
  description = "Address space of the spoke VNet. Must not overlap the hub or other spokes."
  type        = list(string)

  validation {
    condition     = alltrue([for c in var.address_space : can(cidrhost(c, 0))])
    error_message = "Every address_space entry must be a valid CIDR."
  }
}

variable "subnets" {
  description = "Spoke subnets with their NSG rules. Every subnet gets its own NSG."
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
}

variable "hub_vnet_id" {
  description = "ID of the hub VNet."
  type        = string
}

variable "hub_vnet_name" {
  description = "Name of the hub VNet."
  type        = string
}

variable "hub_resource_group_name" {
  description = "Resource group of the hub VNet and its private DNS zones."
  type        = string
}

variable "private_dns_zone_ids" {
  description = "Hub private DNS zones to link to this spoke, keyed by zone name."
  type        = map(string)
  default     = {}
}

variable "allow_forwarded_traffic" {
  description = "Accept traffic forwarded by a hub appliance (set true once a firewall/NVA is in the hub)."
  type        = bool
  default     = false
}

variable "use_hub_gateway" {
  description = "Use the hub's VPN/ExpressRoute gateway. Needs a gateway to exist in the hub."
  type        = bool
  default     = false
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
