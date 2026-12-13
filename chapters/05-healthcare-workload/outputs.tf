output "namespace" {
  value = module.clinical.namespace
}

output "fhir_base_url" {
  description = "Reachable after: kubectl -n clinical port-forward svc/hapi-fhir 8080:80"
  value       = "http://localhost:8080/fhir"
}
