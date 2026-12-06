# Only mints the access token below, it calls no Google API.
provider "google" {}

data "google_client_config" "current" {}

# The DNS endpoint checks Google IAM, so the run's own token is the only credential.
provider "helm" {
  kubernetes = {
    host  = "https://${var.cluster_dns_endpoint}"
    token = data.google_client_config.current.access_token
  }
}
