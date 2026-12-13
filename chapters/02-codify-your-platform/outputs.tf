output "namespace" {
  value = kubernetes_namespace_v1.team_a.metadata[0].name
}

output "podinfo_status" {
  value = helm_release.podinfo.status
}
