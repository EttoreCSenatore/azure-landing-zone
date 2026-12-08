variable "location" {
  description = "Azure region for the state account and the CI identities."
  type        = string
  default     = "brazilsouth"
}

variable "prefix" {
  description = "Short prefix used in every resource name."
  type        = string
  default     = "alz"

  validation {
    condition     = can(regex("^[a-z0-9]{2,6}$", var.prefix))
    error_message = "prefix must be 2-6 lowercase letters or digits (it ends up in a storage account name)."
  }
}

variable "github_repository" {
  description = "GitHub repository allowed to request tokens, as owner/name."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.github_repository))
    error_message = "github_repository must look like owner/name."
  }
}

variable "github_environment" {
  description = "GitHub environment whose jobs may apply changes (protect it with required reviewers)."
  type        = string
  default     = "production"
}

variable "state_replication_type" {
  description = "Replication of the state account. GZRS keeps state through a zone and a region outage."
  type        = string
  default     = "GZRS"
}

variable "state_retention_days" {
  description = "Days that deleted or overwritten state blobs can be restored."
  type        = number
  default     = 30
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default = {
    environment = "shared"
    managed-by  = "terraform"
    workload    = "landing-zone-bootstrap"
  }
}
