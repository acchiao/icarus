locals {
  project_services = {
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
      "billingbudgets.googleapis.com",
      "binaryauthorization.googleapis.com",
      "cloudasset.googleapis.com",
      "cloudkms.googleapis.com",
      "cloudresourcemanager.googleapis.com",
      "cloudtrace.googleapis.com",
      "compute.googleapis.com",
      "container.googleapis.com",
      "containerfilesystem.googleapis.com",
      "containersecurity.googleapis.com",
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
  }

  project_service_pairs = merge([
    for project, services in local.project_services : {
      for service in services : "${project}/${service}" => {
        project = project
        service = service
      }
    }
  ]...)

  project_service_accounts = toset([local.core_project])

  core_project    = "atreides-core"
  core_project_id = google_project.main[local.core_project].project_id
  region          = "us-west4"
}
