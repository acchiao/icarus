variable "billing_account_id" {
  description = "Billing account ID"
  type        = string

  validation {
    condition     = can(regex("^[0-9A-F]{6}-[0-9A-F]{6}-[0-9A-F]{6}$", var.billing_account_id))
    error_message = "Must match XXXXXX-XXXXXX-XXXXXX."
  }
}

variable "kubernetes_service_account_email" {
  description = "Kubernetes stack service account"
  type        = string
}
