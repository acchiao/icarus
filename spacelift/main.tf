# Adopts the stack created outside this config, a stack cannot create itself.
import {
  to = spacelift_stack.admin
  id = "icarus"
}

resource "spacelift_stack" "admin" {
  name = "icarus"

  repository   = "icarus"
  branch       = "main"
  project_root = "spacelift"

  space_id                         = "root"
  manage_state                     = true
  protect_from_deletion            = true
  enable_local_preview             = true
  enable_well_known_secret_masking = true

  opentofu {
    version = "1.13.11"
  }
}

resource "spacelift_space" "workloads" {
  name            = "workloads"
  parent_space_id = "root"

  # Lets stacks here attach policies and contexts defined in root.
  inherit_entities = true
}

resource "spacelift_stack" "gcp" {
  name   = "gcp"
  labels = ["infracost", "trivy"]

  repository   = "icarus"
  branch       = "main"
  project_root = "gcp"

  space_id                         = spacelift_space.workloads.id
  manage_state                     = true
  protect_from_deletion            = true
  enable_local_preview             = true
  enable_well_known_secret_masking = true

  opentofu {
    version = "1.13.11"
  }
}

# Spacelift mints a short-lived token for this account on every run, no key is stored.
resource "spacelift_gcp_service_account" "gcp" {
  stack_id = spacelift_stack.gcp.id

  token_scopes = [
    "https://www.googleapis.com/auth/cloud-platform",
    "https://www.googleapis.com/auth/userinfo.email",
  ]
}

data "spacelift_plugin_template" "trivy" {
  plugin_template_id = "trivy"
}

# Attaches to stacks in this space that carry the stack_label.
resource "spacelift_plugin" "trivy" {
  plugin_template_id = data.spacelift_plugin_template.trivy.id
  name               = "Trivy"
  stack_label        = "trivy"
  space_id           = spacelift_space.workloads.id
}

# Adopts the plugin installed in the Spacelift UI.
import {
  to = spacelift_plugin.infracost
  id = "infracost"
}

data "spacelift_plugin_template" "infracost" {
  plugin_template_id = "infracost"
}

resource "spacelift_plugin" "infracost" {
  plugin_template_id = data.spacelift_plugin_template.infracost.id
  name               = "Infracost"
  stack_label        = "infracost"
  space_id           = "root"
  labels             = ["cost estimation", "infrastructure"]

  # The API key was entered in the UI, a change here would recreate the plugin without it.
  lifecycle {
    ignore_changes = [parameters]
  }
}
