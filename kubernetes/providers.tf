provider "google" {}

ephemeral "google_client_config" "current" {}

provider "helm" {
  kubernetes = {
    host  = "https://${var.cluster_dns_endpoint}"
    token = ephemeral.google_client_config.current.access_token
  }
}
