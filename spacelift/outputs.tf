output "gcp_service_account_email" {
  description = "GCP stack service account"
  value       = spacelift_gcp_service_account.gcp.service_account_email
}

output "kubernetes_service_account_email" {
  description = "Kubernetes stack service account"
  value       = spacelift_gcp_service_account.kubernetes.service_account_email
}
