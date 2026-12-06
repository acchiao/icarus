# Adopts the stack created outside this config, a stack cannot create itself.
import {
  to = spacelift_stack.admin
  id = "icarus"
}

resource "spacelift_stack" "admin" {
  name   = "icarus"
  labels = ["trufflehog"]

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

    # Shows the per-resource refresh and progress lines in run logs.
    logging {
      concise = false
    }
  }
}

# Adopts the role attached outside this config, it is what lets this stack manage the account.
import {
  to = spacelift_role_attachment.admin
  id = "STACK/01M8ZVVD608MB126XTGVVR62KR"
}

resource "spacelift_role_attachment" "admin" {
  stack_id = spacelift_stack.admin.id
  role_id  = "01M8XFBRB44GJ76QF1SMDM0N2H" # Space admin, a system role
  space_id = "root"

  # Destroying this would strip the stack's own access.
  lifecycle {
    prevent_destroy = true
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
  labels = ["infracost-plugin", "trivy", "trufflehog"]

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

    # Shows the per-resource refresh and progress lines in run logs.
    logging {
      concise = false
    }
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
  name               = "trivy"
  stack_label        = "trivy"
  space_id           = spacelift_space.workloads.id
}

# The plugin scans from the stack's project root, one level below the repo's trivy.yaml.
resource "spacelift_environment_variable" "trivy_config" {
  stack_id   = spacelift_stack.gcp.id
  name       = "TRIVY_CONFIG"
  value      = "../trivy.yaml"
  write_only = false
}

data "spacelift_plugin_template" "infracost" {
  plugin_template_id = "infracost"
}

resource "spacelift_plugin" "infracost" {
  plugin_template_id = data.spacelift_plugin_template.infracost.id
  name               = "infracost"
  stack_label        = "infracost-plugin"
  space_id           = "root"

  parameters = {
    infracost_api_key = var.infracost_api_key
  }
}

# Hides the Infracost upgrade notice. The plugin needs the v0.10 tool in the runner image.
resource "spacelift_environment_variable" "infracost_skip_update_check" {
  stack_id   = spacelift_stack.gcp.id
  name       = "INFRACOST_SKIP_UPDATE_CHECK"
  value      = "true"
  write_only = false
}

data "spacelift_plugin_template" "trufflehog" {
  plugin_template_id = "trufflehog"
}

# In root so it reaches this stack and, through inheritance, the workloads space.
resource "spacelift_plugin" "trufflehog" {
  plugin_template_id = data.spacelift_plugin_template.trufflehog.id
  name               = "trufflehog"
  stack_label        = "trufflehog"
  space_id           = "root"
}
