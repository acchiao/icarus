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

import {
  to = google_compute_network.gke
  id = "projects/atreides-core/global/networks/gke-network"
}

resource "google_compute_network" "gke" {
  project                 = google_project.main["atreides-core"].project_id
  name                    = "gke-network"
  auto_create_subnetworks = false
  routing_mode            = "GLOBAL"
}

import {
  to = google_compute_subnetwork.gke
  id = "projects/atreides-core/regions/us-west4/subnetworks/gke-subnet"
}

resource "google_compute_subnetwork" "gke" {
  project       = google_project.main["atreides-core"].project_id
  name          = "gke-subnet"
  region        = "us-west4"
  network       = google_compute_network.gke.id
  ip_cidr_range = "10.0.0.0/20"

  secondary_ip_range {
    range_name    = "ip-range-pods"
    ip_cidr_range = "10.4.0.0/16"
  }

  secondary_ip_range {
    range_name    = "ip-range-svc"
    ip_cidr_range = "10.8.0.0/20"
  }
}
