# GCP-0010 covers a create-time setting, these projects are imported and never created here.
# GCP-0079: Data Access audit logs are off to limit log volume.
#trivy:ignore:GCP-0010
#trivy:ignore:GCP-0079
resource "google_project" "main" {
  #checkov:skip=CKV_GCP_27:Create-time setting, these projects are imported and never created here.
  #checkov:skip=CKV2_GCP_5:Data Access audit logs are off to limit log volume.
  for_each = local.project_services

  project_id = each.key
  name       = each.key

  # Dropping a project from the list must never delete it.
  deletion_policy = "PREVENT"
}

resource "google_project_service" "main" {
  for_each = local.project_service_pairs

  project = google_project.main[each.value.project].project_id
  service = each.value.service

  # Dropping an entry stops managing the API, it never disables it.
  disable_on_destroy = false
}

resource "google_service_account" "project" {
  for_each = local.project_service_accounts

  project      = google_project.main[each.key].project_id
  account_id   = each.key
  display_name = "${each.key} Project Service Account"

  # Dropping an entry would delete the account, unlike the APIs above.
  lifecycle {
    prevent_destroy = true
  }
}

# GCP-0029 and GCP-0076: flow logs are off to limit log volume.
# GCP-0075: Private Google Access has no effect on a proxy-only subnet.
#trivy:ignore:GCP-0029
#trivy:ignore:GCP-0076
#trivy:ignore:GCP-0075
module "network" {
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

# GCP-0057: the module sets GKE_METADATA through a dynamic block the check cannot read.
# GCP-0052 and GCP-0060: the module unsets the legacy service fields these checks read once monitoring components are set.
#trivy:ignore:GCP-0057
#trivy:ignore:GCP-0052
#trivy:ignore:GCP-0060
module "gke" {
  source  = "terraform-google-modules/kubernetes-engine/google//modules/private-cluster"
  version = "47.1.0"

  project_id        = local.core_project_id
  name              = "main"
  regional          = false
  zones             = ["us-west4-a"]
  network           = module.network.network_name
  subnetwork        = module.network.subnets["${local.region}/gke-subnet"].name
  ip_range_pods     = "ip-range-pods"
  ip_range_services = "ip-range-svc"

  cluster_resource_labels = {
    managed-by = "opentofu"
  }

  enable_private_nodes   = true
  master_ipv4_cidr_block = "172.16.0.16/28"

  # No public endpoint, kubectl goes through the IAM-gated DNS endpoint.
  enable_private_endpoint    = true
  dns_allow_external_traffic = true

  # Installs the Gateway API resources, a Gateway object then provisions a Google load balancer.
  gateway_api_channel = "CHANNEL_STANDARD"

  enable_vertical_pod_autoscaling = true

  # Dataplane V2 enforces NetworkPolicy without the Calico add-on.
  datapath_provider = "ADVANCED_DATAPATH"

  # Managed Prometheus bills every sample, the system metrics are free.
  monitoring_enable_managed_prometheus = false
  monitoring_enabled_components        = ["SYSTEM_COMPONENTS"]

  logging_enabled_components = ["SYSTEM_COMPONENTS", "WORKLOADS"]

  # Scaling the cluster to zero needs 1.37.1-gke.3020000 or later, which only RAPID offers.
  release_channel    = "RAPID"
  kubernetes_version = "1.37"

  # Off so a change that replaces the cluster can apply.
  deletion_protection = false

  remove_default_node_pool = true

  node_pools = [
    {
      name         = "spot"
      machine_type = "e2-standard-2"
      spot         = true
      disk_size_gb = 20
      disk_type    = "pd-balanced"
      min_count    = 0
      max_count    = 3
      # System pods need one node until scale to zero is switched on.
      initial_node_count = 1
    },
  ]
}

# Nodes pull images from Artifact Registry. The module's grant_registry_access would also open every bucket.
resource "google_project_iam_member" "gke_artifact_registry" {
  project = local.core_project_id
  role    = "roles/artifactregistry.reader"
  member  = "serviceAccount:${module.gke.service_account}"
}

# Private nodes have no external IPs, so they need NAT for egress.
module "cloud_router" {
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

# Lets the kubernetes Spacelift stack reach the cluster and manage every object in it.
# GCP-0007: no narrower predefined role can create the cluster-wide RBAC objects that charts ship.
#trivy:ignore:GCP-0007
resource "google_project_iam_member" "kubernetes_stack" {
  #checkov:skip=CKV_GCP_42:No narrower predefined role can create the cluster-wide RBAC objects that charts ship.
  project = local.core_project_id
  role    = "roles/container.admin"
  member  = "serviceAccount:gcp-01m95bad2q5qeg10ttcsh9a9nk@us-spacelift.iam.gserviceaccount.com"
}
