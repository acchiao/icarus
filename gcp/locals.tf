locals {
  # Enabled APIs per project, as found on 2026-12-03.
  project_services = {
    arrakyyn = [
      "analyticshub.googleapis.com",
      "artifactregistry.googleapis.com",
      "autoscaling.googleapis.com",
      "bigquery.googleapis.com",
      "bigqueryconnection.googleapis.com",
      "bigquerydatapolicy.googleapis.com",
      "bigquerydatatransfer.googleapis.com",
      "bigquerymigration.googleapis.com",
      "bigqueryreservation.googleapis.com",
      "bigquerystorage.googleapis.com",
      "cloudapis.googleapis.com",
      "cloudtrace.googleapis.com",
      "compute.googleapis.com",
      "container.googleapis.com",
      "containerfilesystem.googleapis.com",
      "containerregistry.googleapis.com",
      "dataform.googleapis.com",
      "dataplex.googleapis.com",
      "datastore.googleapis.com",
      "dns.googleapis.com",
      "gkebackup.googleapis.com",
      "iam.googleapis.com",
      "iamcredentials.googleapis.com",
      "logging.googleapis.com",
      "monitoring.googleapis.com",
      "networkconnectivity.googleapis.com",
      "oslogin.googleapis.com",
      "pubsub.googleapis.com",
      "servicemanagement.googleapis.com",
      "serviceusage.googleapis.com",
      "sql-component.googleapis.com",
      "storage-api.googleapis.com",
      "storage-component.googleapis.com",
      "storage.googleapis.com",
      "telemetry.googleapis.com",
    ]
    atreides-core = [
      "analyticshub.googleapis.com",
      "artifactregistry.googleapis.com",
      "autoscaling.googleapis.com",
      "bigquery.googleapis.com",
      "bigqueryconnection.googleapis.com",
      "bigquerydatapolicy.googleapis.com",
      "bigquerydatatransfer.googleapis.com",
      "bigquerymigration.googleapis.com",
      "bigqueryreservation.googleapis.com",
      "bigquerystorage.googleapis.com",
      "cloudasset.googleapis.com",
      "cloudkms.googleapis.com",
      "cloudresourcemanager.googleapis.com",
      "cloudtrace.googleapis.com",
      "compute.googleapis.com",
      "container.googleapis.com",
      "containerfilesystem.googleapis.com",
      "containerregistry.googleapis.com",
      "dataform.googleapis.com",
      "dataplex.googleapis.com",
      "dns.googleapis.com",
      "gkebackup.googleapis.com",
      "iam.googleapis.com",
      "iamcredentials.googleapis.com",
      "logging.googleapis.com",
      "monitoring.googleapis.com",
      "networkconnectivity.googleapis.com",
      "oslogin.googleapis.com",
      "privateca.googleapis.com",
      "pubsub.googleapis.com",
      "secretmanager.googleapis.com",
      "serviceusage.googleapis.com",
      "stackdriver.googleapis.com",
      "storage-api.googleapis.com",
      "storage.googleapis.com",
      "sts.googleapis.com",
      "telemetry.googleapis.com",
    ]
    atreides-development = [
      "analyticshub.googleapis.com",
      "artifactregistry.googleapis.com",
      "autoscaling.googleapis.com",
      "bigquery.googleapis.com",
      "bigqueryconnection.googleapis.com",
      "bigquerydatapolicy.googleapis.com",
      "bigquerydatatransfer.googleapis.com",
      "bigquerymigration.googleapis.com",
      "bigqueryreservation.googleapis.com",
      "bigquerystorage.googleapis.com",
      "compute.googleapis.com",
      "container.googleapis.com",
      "containerfilesystem.googleapis.com",
      "containerregistry.googleapis.com",
      "dataform.googleapis.com",
      "dataplex.googleapis.com",
      "dns.googleapis.com",
      "generativelanguage.googleapis.com",
      "gkebackup.googleapis.com",
      "iam.googleapis.com",
      "iamcredentials.googleapis.com",
      "monitoring.googleapis.com",
      "networkconnectivity.googleapis.com",
      "oslogin.googleapis.com",
      "pubsub.googleapis.com",
      "storage-api.googleapis.com",
      "telemetry.googleapis.com",
    ]
  }

  # One entry per project and API, keyed "project/api".
  project_service_pairs = merge([
    for project, services in local.project_services : {
      for service in services : "${project}/${service}" => {
        project = project
        service = service
      }
    }
  ]...)

  # Projects that carry a service account named after the project.
  project_service_accounts = toset(["atreides-core", "atreides-development"])

  # Project and region that hold the GKE cluster and its network.
  core_project_id = google_project.main["atreides-core"].project_id
  region          = "us-west4"
}
