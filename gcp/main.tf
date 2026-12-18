resource "google_project" "main" {
  #checkov:skip=CKV_GCP_27
  #checkov:skip=CKV2_GCP_5

  for_each = local.project_services

  project_id = each.key
  name       = each.key

  deletion_policy = "PREVENT"

  lifecycle {
    destroy = false
  }
}

resource "google_project_service" "main" {
  for_each = local.project_service_pairs

  project = google_project.main[each.value.project].project_id
  service = each.value.service

  disable_on_destroy = false
}

resource "google_billing_budget" "main" {
  billing_account = var.billing_account_id
  display_name    = "icarus"

  budget_filter {
    credit_types_treatment = "INCLUDE_ALL_CREDITS"
  }

  amount {
    specified_amount {
      units = "15"
    }
  }

  threshold_rules {
    threshold_percent = 0.5
  }

  threshold_rules {
    threshold_percent = 1.0
  }

  threshold_rules {
    threshold_percent = 1.0
    spend_basis       = "FORECASTED_SPEND"
  }

  depends_on = [google_project_service.main["atreides-core/billingbudgets.googleapis.com"]]
}

resource "google_service_account" "project" {
  for_each = local.project_service_accounts

  project      = google_project.main[each.key].project_id
  account_id   = each.key
  display_name = "${each.key} Project Service Account"

  lifecycle {
    prevent_destroy = true
    destroy         = false
  }
}

module "network" {
  #checkov:skip=CKV_TF_1
  #checkov:skip=CKV2_GCP_18

  source  = "terraform-google-modules/network/google"
  version = "18.4.0"

  project_id   = local.core_project_id
  network_name = "gke-network"
  routing_mode = "GLOBAL"

  subnets = [
    {
      subnet_name           = "gke-subnet"
      subnet_ip             = "10.0.0.0/20"
      subnet_region         = local.region
      subnet_private_access = "true"
    },
    {
      subnet_name   = "proxy-only-subnet"
      subnet_ip     = "10.129.0.0/23"
      subnet_region = local.region
      purpose       = "REGIONAL_MANAGED_PROXY"
      role          = "ACTIVE"
    },
  ]

  secondary_ranges = {
    gke-subnet = [
      {
        range_name    = "ip-range-pods"
        ip_cidr_range = "10.4.0.0/16"
      },
      {
        range_name    = "ip-range-svc"
        ip_cidr_range = "10.8.0.0/20"
      },
    ]
  }
}

resource "google_kms_project_autokey_config" "core" {
  project                     = local.core_project_id
  key_project_resolution_mode = "RESOURCE_PROJECT"
}

resource "google_project_service_identity" "kms" {
  provider = google-beta

  project = local.core_project_id
  service = "cloudkms.googleapis.com"
}

resource "google_project_iam_member" "kms_autokey" {
  #checkov:skip=CKV_GCP_42

  project = local.core_project_id
  role    = "roles/cloudkms.admin"
  member  = "serviceAccount:service-${google_project.main[local.core_project].number}@gcp-sa-cloudkms.iam.gserviceaccount.com"

  depends_on = [google_project_service_identity.kms]
}

resource "google_kms_key_handle" "gke" {
  project                = local.core_project_id
  name                   = "gke-main"
  location               = local.region
  resource_type_selector = "container.googleapis.com/Cluster"

  depends_on = [
    google_kms_project_autokey_config.core,
    google_project_iam_member.kms_autokey,
  ]

  lifecycle {
    prevent_destroy = true
  }
}

module "gke" {
  #checkov:skip=CKV_TF_1
  #checkov:skip=CKV_GCP_10
  #checkov:skip=CKV_GCP_68
  #checkov:skip=CKV_GCP_69
  #checkov:skip=CKV_GCP_72

  source  = "terraform-google-modules/kubernetes-engine/google//modules/private-cluster"
  version = "47.1.0"

  project_id        = local.core_project_id
  name              = "main"
  regional          = false
  zones             = ["${local.region}-a"]
  network           = module.network.network_name
  subnetwork        = module.network.subnets["${local.region}/gke-subnet"].name
  ip_range_pods     = "ip-range-pods"
  ip_range_services = "ip-range-svc"

  cluster_resource_labels = {
    managed-by = "opentofu"
  }

  enable_private_nodes   = true
  master_ipv4_cidr_block = "172.16.0.16/28"

  enable_private_endpoint    = true
  dns_allow_external_traffic = true

  add_master_webhook_firewall_rules = true
  firewall_inbound_ports            = ["15017"]

  gateway_api_channel = "CHANNEL_STANDARD"

  enable_vertical_pod_autoscaling = true

  cluster_autoscaling = {
    enabled             = false
    autoscaling_profile = "OPTIMIZE_UTILIZATION"
    gpu_resources       = []
    auto_repair         = true
    auto_upgrade        = true
  }

  enable_cost_allocation = true

  security_posture_mode = "BASIC"

  enable_binary_authorization = true

  rbac_binding_config = {
    enable_insecure_binding_system_authenticated   = false
    enable_insecure_binding_system_unauthenticated = false
  }

  database_encryption = [{
    state    = "ENCRYPTED"
    key_name = google_kms_key_handle.gke.kms_key
  }]

  datapath_provider = "ADVANCED_DATAPATH"

  enable_fqdn_network_policy               = true
  enable_cilium_clusterwide_network_policy = true

  enable_intranode_visibility = true

  dns_cache = true

  monitoring_enable_managed_prometheus = false
  monitoring_enabled_components        = ["SYSTEM_COMPONENTS"]

  logging_enabled_components = ["SYSTEM_COMPONENTS", "WORKLOADS"]

  release_channel    = "RAPID"
  kubernetes_version = "1.37"

  deletion_protection = false

  remove_default_node_pool = true

  node_pools = [
    {
      name               = "spot"
      machine_type       = "e2-standard-2"
      spot               = true
      disk_size_gb       = 20
      disk_type          = "pd-balanced"
      min_count          = 0
      max_count          = 3
      initial_node_count = 1
      enable_secure_boot = true
    },
  ]
}

resource "google_project_iam_member" "gke_artifact_registry" {
  project = local.core_project_id
  role    = "roles/artifactregistry.reader"
  member  = "serviceAccount:${module.gke.service_account}"
}

module "cloud_router" {
  #checkov:skip=CKV_TF_1

  source  = "terraform-google-modules/cloud-router/google"
  version = "9.1.0"

  project_id = local.core_project_id
  name       = "nat-router"
  region     = local.region
  network    = module.network.network_name

  nats = [
    {
      name                               = "router-nat"
      nat_ip_allocate_option             = "AUTO_ONLY"
      source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
      log_config = {
        enable = false
      }
    },
  ]
}

resource "google_project_iam_member" "kubernetes_stack" {
  project = local.core_project_id
  role    = "roles/container.admin"
  member  = "serviceAccount:${var.kubernetes_service_account_email}"
}
