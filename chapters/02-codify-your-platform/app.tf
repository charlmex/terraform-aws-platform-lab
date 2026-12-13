# A small demo app, installed with Helm from an OCI registry.
resource "helm_release" "podinfo" {
  name       = "podinfo"
  namespace  = kubernetes_namespace_v1.team_a.metadata[0].name
  repository = "oci://ghcr.io/stefanprodan/charts"
  chart      = "podinfo"
  version    = "6.11.0"

  wait    = true
  timeout = 300

  values = [yamlencode({
    replicaCount = 2
    resources = {
      requests = { cpu = "50m", memory = "64Mi" }
      limits   = { cpu = "200m", memory = "128Mi" }
    }
  })]

  # The quota is enforced on admission, so it has to exist before any pod.
  depends_on = [kubernetes_resource_quota_v1.team_a, kubernetes_limit_range_v1.team_a]
}
