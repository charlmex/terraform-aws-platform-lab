locals {
  labels = merge(var.labels, {
    "platform.lab/tenant"                = var.name
    "app.kubernetes.io/managed-by"       = "terraform"
    "pod-security.kubernetes.io/enforce" = var.pod_security
  })
}

resource "kubernetes_namespace_v1" "this" {
  metadata {
    name   = var.name
    labels = local.labels
  }
}

resource "kubernetes_resource_quota_v1" "this" {
  metadata {
    name      = "tenant-quota"
    namespace = kubernetes_namespace_v1.this.metadata[0].name
  }

  spec {
    hard = {
      "requests.cpu"    = var.quota.requests_cpu
      "requests.memory" = var.quota.requests_memory
      "limits.cpu"      = var.quota.limits_cpu
      "limits.memory"   = var.quota.limits_memory
      "pods"            = tostring(var.quota.pods)
    }
  }
}

resource "kubernetes_limit_range_v1" "this" {
  metadata {
    name      = "tenant-defaults"
    namespace = kubernetes_namespace_v1.this.metadata[0].name
  }

  spec {
    limit {
      type = "Container"
      default_request = {
        cpu    = var.default_container_limits.request_cpu
        memory = var.default_container_limits.request_memory
      }
      default = {
        cpu    = var.default_container_limits.limit_cpu
        memory = var.default_container_limits.limit_memory
      }
    }
  }
}

resource "kubernetes_role_binding_v1" "owners" {
  count = length(var.owners) > 0 ? 1 : 0

  metadata {
    name      = "tenant-owners"
    namespace = kubernetes_namespace_v1.this.metadata[0].name
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = "edit"
  }

  dynamic "subject" {
    for_each = toset(var.owners)
    content {
      api_group = "rbac.authorization.k8s.io"
      kind      = "Group"
      name      = subject.value
    }
  }
}

# Default deny for ingress, then allow traffic from inside the tenant
# and from any namespace listed in allow_ingress_from_namespaces.
resource "kubernetes_network_policy_v1" "default_deny" {
  metadata {
    name      = "default-deny-ingress"
    namespace = kubernetes_namespace_v1.this.metadata[0].name
  }

  spec {
    pod_selector {}
    policy_types = ["Ingress"]
  }
}

resource "kubernetes_network_policy_v1" "allow" {
  metadata {
    name      = "allow-same-tenant"
    namespace = kubernetes_namespace_v1.this.metadata[0].name
  }

  spec {
    pod_selector {}
    policy_types = ["Ingress"]

    ingress {
      from {
        pod_selector {}
      }

      dynamic "from" {
        for_each = toset(var.allow_ingress_from_namespaces)
        content {
          namespace_selector {
            match_labels = {
              "kubernetes.io/metadata.name" = from.value
            }
          }
        }
      }
    }
  }
}
