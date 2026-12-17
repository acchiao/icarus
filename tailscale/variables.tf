variable "tailscale_client_id" {
  description = "Tailscale federated identity client ID"
  type        = string

  validation {
    condition     = length(var.tailscale_client_id) > 0
    error_message = "Must not be empty."
  }
}
