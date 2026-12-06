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

  project_id   = google_project.main["atreides-core"].project_id
  network_name = "gke-network"
  routing_mode = "GLOBAL"

  subnets = [
    {
      subnet_name   = "gke-subnet"
      subnet_ip     = "10.0.0.0/20"
      subnet_region = "us-west4"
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
