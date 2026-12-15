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

  autodeploy = true

  opentofu {
    version = local.opentofu_version

    logging {
      concise = false
    }
  }
}

resource "spacelift_role_attachment" "admin" {
  stack_id = spacelift_stack.admin.id
  role_id  = "01M8XFBRB44GJ76QF1SMDM0N2H"
  space_id = "root"

  lifecycle {
    prevent_destroy = true
  }
}

resource "spacelift_space" "workloads" {
  name            = "workloads"
  parent_space_id = "root"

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

  autodeploy = true

  opentofu {
    version = local.opentofu_version

    logging {
      concise = false
    }
  }
}

resource "spacelift_gcp_service_account" "gcp" {
  stack_id = spacelift_stack.gcp.id

  token_scopes = [
    "https://www.googleapis.com/auth/cloud-platform",
    "https://www.googleapis.com/auth/userinfo.email",
  ]
}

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

  autodeploy = true

  opentofu {
    version = local.opentofu_version

    logging {
      concise = false
    }
  }
}

resource "spacelift_gcp_service_account" "kubernetes" {
  stack_id = spacelift_stack.kubernetes.id

  token_scopes = [
    "https://www.googleapis.com/auth/cloud-platform",
    "https://www.googleapis.com/auth/userinfo.email",
  ]
}

resource "spacelift_stack_dependency" "kubernetes_gcp" {
  stack_id            = spacelift_stack.kubernetes.id
  depends_on_stack_id = spacelift_stack.gcp.id
}

resource "spacelift_stack_dependency_reference" "cluster_dns_endpoint" {
  stack_dependency_id = spacelift_stack_dependency.kubernetes_gcp.id
  output_name         = "cluster_dns_endpoint"
  input_name          = "TF_VAR_cluster_dns_endpoint"
}

resource "spacelift_stack_dependency" "gcp_admin" {
  stack_id            = spacelift_stack.gcp.id
  depends_on_stack_id = spacelift_stack.admin.id
}

resource "spacelift_stack_dependency_reference" "kubernetes_service_account_email" {
  stack_dependency_id = spacelift_stack_dependency.gcp_admin.id
  output_name         = "kubernetes_service_account_email"
  input_name          = "TF_VAR_kubernetes_service_account_email"
}

resource "spacelift_stack" "tailscale" {
  name = "tailscale"

  repository   = "icarus"
  branch       = "main"
  project_root = "tailscale"

  space_id                         = spacelift_space.workloads.id
  manage_state                     = true
  protect_from_deletion            = true
  enable_local_preview             = true
  enable_well_known_secret_masking = true

  autodeploy = true

  opentofu {
    version = local.opentofu_version

    logging {
      concise = false
    }
  }
}
