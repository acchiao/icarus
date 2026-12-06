# Created by hand first, a stack cannot create itself.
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

  # A tracked run applies without waiting for confirmation.
  autodeploy = true

  opentofu {
    version = local.opentofu_version

    # Shows the per-resource refresh and progress lines in run logs.
    logging {
      concise = false
    }
  }
}

# Attached by hand first, it is what lets this stack manage the account.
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
  name = "gcp"

  repository   = "icarus"
  branch       = "main"
  project_root = "gcp"

  space_id                         = spacelift_space.workloads.id
  manage_state                     = true
  protect_from_deletion            = true
  enable_local_preview             = true
  enable_well_known_secret_masking = true

  # A tracked run applies without waiting for confirmation.
  autodeploy = true

  opentofu {
    version = local.opentofu_version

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

# Installs in-cluster software. Kept apart from gcp so a cluster change cannot break this plan.
resource "spacelift_stack" "kubernetes" {
  name = "kubernetes"

  repository   = "icarus"
  branch       = "main"
  project_root = "kubernetes"

  space_id                         = spacelift_space.workloads.id
  manage_state                     = true
  protect_from_deletion            = true
  enable_local_preview             = true
  enable_well_known_secret_masking = true

  # A tracked run applies without waiting for confirmation.
  autodeploy = true

  opentofu {
    version = local.opentofu_version

    # Shows the per-resource refresh and progress lines in run logs.
    logging {
      concise = false
    }
  }
}

# The cluster's DNS endpoint accepts this account's token once it holds a GKE role.
resource "spacelift_gcp_service_account" "kubernetes" {
  stack_id = spacelift_stack.kubernetes.id

  token_scopes = [
    "https://www.googleapis.com/auth/cloud-platform",
    "https://www.googleapis.com/auth/userinfo.email",
  ]
}

# A gcp run that changes the endpoint triggers kubernetes after it, with the new value.
resource "spacelift_stack_dependency" "kubernetes_gcp" {
  stack_id            = spacelift_stack.kubernetes.id
  depends_on_stack_id = spacelift_stack.gcp.id
}

resource "spacelift_stack_dependency_reference" "cluster_dns_endpoint" {
  stack_dependency_id = spacelift_stack_dependency.kubernetes_gcp.id
  output_name         = "cluster_dns_endpoint"
  input_name          = "TF_VAR_cluster_dns_endpoint"
}
