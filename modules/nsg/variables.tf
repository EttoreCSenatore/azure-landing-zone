variable "name" {
  description = "Name of the network security group."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the NSG."
  type        = string
}

variable "rules" {
  description = "Allow or deny rules. Priorities 100-4000; 4096 is reserved for the baseline deny rules."
  type = list(object({
    name                         = string
    description                  = optional(string, "")
    priority                     = number
    direction                    = string
    access                       = string
    protocol                     = string
    source_address_prefixes      = list(string)
    destination_address_prefixes = list(string)
    destination_port_ranges      = list(string)
  }))
  default = []

  validation {
    condition     = alltrue([for r in var.rules : r.priority >= 100 && r.priority <= 4000])
    error_message = "Rule priorities must be between 100 and 4000."
  }

  validation {
    condition     = alltrue([for r in var.rules : contains(["Inbound", "Outbound"], r.direction) && contains(["Allow", "Deny"], r.access)])
    error_message = "direction must be Inbound or Outbound, and access Allow or Deny."
  }

  validation {
    condition     = length(var.rules) == length(distinct([for r in var.rules : "${r.direction}-${r.priority}"]))
    error_message = "Two rules share the same priority in the same direction."
  }

  validation {
    condition     = length(var.rules) == length(distinct([for r in var.rules : r.name]))
    error_message = "Rule names must be unique."
  }

  validation {
    condition = alltrue([
      for r in var.rules : !(
        r.direction == "Inbound" && r.access == "Allow" &&
        anytrue([for p in r.source_address_prefixes : contains(["*", "0.0.0.0/0", "Internet", "Any"], p)]) &&
        anytrue([for p in r.destination_port_ranges : contains(["*", "22", "3389"], p)])
      )
    ])
    error_message = "Inbound SSH, RDP or all ports from the internet is not allowed. Use Azure Bastion or a private path."
  }
}

variable "deny_all_inbound" {
  description = "Add an explicit DenyAllInbound rule at priority 4096."
  type        = bool
  default     = true
}

variable "deny_internet_outbound" {
  description = "Add an explicit DenyInternetOutbound rule at priority 4096."
  type        = bool
  default     = true
}

variable "enable_diagnostics" {
  description = "Send NSG events and rule counters to Log Analytics."
  type        = bool
  default     = false
}

variable "log_analytics_workspace_id" {
  description = "Workspace for diagnostics. Required when enable_diagnostics is true."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags for the NSG."
  type        = map(string)
  default     = {}
}
