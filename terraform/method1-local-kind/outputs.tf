output "created_namespaces" {
  description = "List of Terraform-managed Kubernetes namespaces for cap03-saas-python-s3-platform"
  value       = [for ns in kubernetes_namespace.cap03_envs : ns.metadata[0].name]
}
