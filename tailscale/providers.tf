provider "tailscale" {
  oauth_client_id                          = var.tailscale_client_id
  identity_token_environment_variable_name = "SPACELIFT_OIDC_TOKEN"
}
