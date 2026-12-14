output "cluster_dns_endpoint" {
  description = "Cluster DNS endpoint hostname"
  value       = module.gke.endpoint_dns
}
