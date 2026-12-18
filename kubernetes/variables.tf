variable "apps_repository_url" {
  description = "Git repository for Argo CD applications"
  type        = string
  default     = "https://github.com/acchiao/icarus.git"
}

variable "cluster_dns_endpoint" {
  description = "Cluster DNS endpoint hostname"
  type        = string
}

variable "tailnet_domain" {
  description = "Tailnet DNS name"
  type        = string
  default     = "tail214a5.ts.net"
}

variable "tailscale_client_id" {
  description = "Tailscale federated identity client ID"
  type        = string

  validation {
    condition     = length(var.tailscale_client_id) > 0
    error_message = "Must not be empty."
  }
}
