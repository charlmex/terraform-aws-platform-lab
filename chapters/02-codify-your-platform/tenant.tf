# One tenant written out by hand. Chapter 03 turns this into a module.

resource "kubernetes_namespace_v1" "team_a" {
  metadata {
    name = "team-a"
    labels = {
      "platform.lab/tenant"                = "team-a"
      "app.kubernetes.io/managed-by"       = "terraform"
      "pod-security.kubernetes.io/enforce" = "baseline"
    }
  }
}

resource "kubernetes_resource_quota_v1" "team_a" {
  metadata {
    name      = "tenant-quota"
    namespace = kubernetes_namespace_v1.team_a.metadata[0].name
  }

  spec {
    hard = {
      "requests.cpu"    = "1"
      "requests.memory" = "1Gi"
      "limits.cpu"      = "2"
      "limits.memory"   = "2Gi"
      "pods"            = "10"
    }
  }
}

resource "kubernetes_limit_range_v1" "team_a" {
  metadata {
    name      = "tenant-defaults"
    namespace = kubernetes_namespace_v1.team_a.metadata[0].name
  }

  spec {
    limit {
      type            = "Container"
      default_request = { cpu = "50m", memory = "64Mi" }
      default         = { cpu = "250m", memory = "256Mi" }
    }
  }
}

resource "kubernetes_role_binding_v1" "team_a_owners" {
  metadata {
    name      = "tenant-owners"
    namespace = kubernetes_namespace_v1.team_a.metadata[0].name
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = "edit"
  }

  subject {
    api_group = "rbac.authorization.k8s.io"
    kind      = "Group"
    name      = "team-a-devs"
  }
}

resource "kubernetes_network_policy_v1" "team_a_default_deny" {
  metadata {
    name      = "default-deny-ingress"
    namespace = kubernetes_namespace_v1.team_a.metadata[0].name
  }

  spec {
    pod_selector {}
    policy_types = ["Ingress"]
  }
}

resource "kubernetes_network_policy_v1" "team_a_allow_same_tenant" {
  metadata {
    name      = "allow-same-tenant"
    namespace = kubernetes_namespace_v1.team_a.metadata[0].name
  }

  spec {
    pod_selector {}
    policy_types = ["Ingress"]

    ingress {
      from {
        pod_selector {}
      }
    }
  }
}
