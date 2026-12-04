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
  labels = ["infracost"]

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
