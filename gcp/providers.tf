# Spacelift's service account lives in a Spacelift project, so without this
# API quota is charged there, to a project we do not control.
provider "google" {
  billing_project       = "atreides-core"
  user_project_override = true
}

provider "google-beta" {
  billing_project       = "atreides-core"
  user_project_override = true
}
