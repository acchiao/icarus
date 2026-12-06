output "cluster_dns_endpoint" {
  description = "Hostname of the cluster's IAM-gated DNS endpoint, read by the kubernetes stack"
  value       = module.gke.endpoint_dns
}
