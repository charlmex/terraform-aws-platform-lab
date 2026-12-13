output "namespaces" {
  value = { for k, t in module.tenant : k => t.namespace }
}
