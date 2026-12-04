variable "infracost_api_key" {
  description = "Infracost API key, set as the secret TF_VAR_infracost_api_key on this stack"
  type        = string
  sensitive   = true
}
