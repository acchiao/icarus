resource "tailscale_dns_nameservers" "main" {
  nameservers = ["8.8.8.8", "8.8.4.4", "2001:4860:4860::8888", "2001:4860:4860::8844"]
}

resource "tailscale_dns_preferences" "main" {
  magic_dns = true
}

resource "tailscale_tailnet_settings" "main" {
  https_enabled              = true
  acls_externally_managed_on = true
}
