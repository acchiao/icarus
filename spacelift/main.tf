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
