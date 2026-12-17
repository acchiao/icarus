resource "tailscale_dns_preferences" "main" {
  magic_dns = true
}

resource "tailscale_tailnet_settings" "main" {
  https_enabled              = true
  acls_externally_managed_on = true
}
