# The check covers a create-time setting, these projects are imported and never created here.
#trivy:ignore:GCP-0010
resource "google_project" "main" {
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

module "network" {
  source  = "terraform-google-modules/network/google"
  version = "~> 18.3"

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

# The module manages the network with google-beta, and state cannot move across
# providers, so it is forgotten here and adopted by the import below.
removed {
  from = google_compute_network.gke

  lifecycle {
    destroy = false
  }
}

moved {
  from = google_compute_subnetwork.gke
  to   = module.network.module.subnets.google_compute_subnetwork.subnetwork["us-west4/gke-subnet"]
}

import {
  to = module.network.module.vpc.google_compute_network.network
  id = "projects/atreides-core/global/networks/gke-network"
}

import {
  to = module.network.module.subnets.google_compute_subnetwork.subnetwork["us-west4/gke-subnet"]
  id = "projects/atreides-core/regions/us-west4/subnetworks/gke-subnet"
}

# The module sets GKE_METADATA through a dynamic block the check cannot read.
#trivy:ignore:GCP-0057
module "gke" {
  source  = "terraform-google-modules/kubernetes-engine/google//modules/private-cluster"
  version = "~> 47.1"

  project_id        = local.core_project_id
  name              = "main"
  regional          = false
  zones             = ["us-west4-a"]
  network           = module.network.network_name
  subnetwork        = module.network.subnets["${local.region}/gke-subnet"].name
  ip_range_pods     = "ip-range-pods"
  ip_range_services = "ip-range-svc"

  enable_private_nodes   = true
  master_ipv4_cidr_block = "172.16.0.16/28"

  # No public endpoint, kubectl goes through the IAM-gated DNS endpoint.
  enable_private_endpoint    = true
  dns_allow_external_traffic = true

  # Cluster logs would exceed the Cloud Logging free tier.
  logging_service = "none"

  # Scaling the cluster to zero needs 1.37.1-gke.3020000 or later, which only RAPID offers.
  release_channel    = "RAPID"
  kubernetes_version = "1.37"

  remove_default_node_pool = true

  node_pools = [
    {
      name         = "spot"
      machine_type = "e2-standard-2"
      spot         = true
      disk_size_gb = 20
      min_count    = 0
      max_count    = 3
      # System pods need one node until scale to zero is switched on.
      initial_node_count = 1
    },
  ]
}

# Private nodes have no external IPs, so they need NAT for egress.
module "cloud_router" {
  source  = "terraform-google-modules/cloud-router/google"
  version = "~> 9.1"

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

module "address" {
  source  = "terraform-google-modules/address/google"
  version = "~> 5.1"

  project_id   = local.core_project_id
  region       = local.region
  names        = ["gke-ingress"]
  address_type = "EXTERNAL"
  network_tier = "STANDARD"
}
