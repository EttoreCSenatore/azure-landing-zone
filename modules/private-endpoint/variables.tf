variable "name" {
  description = "Name stem for the endpoint, its NIC and its connection."
  type        = string
}

variable "location" {
  description = "Azure region (same as the subnet's VNet)."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group of the endpoint (usually the workload's)."
  type        = string
}

variable "subnet_id" {
  description = "Subnet the endpoint's NIC is placed in."
  type        = string
}

variable "target_resource_id" {
  description = "Resource exposed through Private Link."
  type        = string
}

variable "subresource_name" {
  description = "Private Link sub-resource, e.g. blob, file, vault, sqlServer."
  type        = string
}

variable "private_dns_zone_ids" {
  description = "Private DNS zones the endpoint registers its record in."
  type        = list(string)

  validation {
    condition     = length(var.private_dns_zone_ids) > 0
    error_message = "Give at least one private DNS zone, otherwise clients keep resolving the public IP."
  }
}

variable "tags" {
  description = "Tags for the endpoint."
  type        = map(string)
  default     = {}
}
