provider "google" {
  billing_project       = local.core_project
  user_project_override = true
}

provider "google-beta" {
  billing_project       = local.core_project
  user_project_override = true
}
