# A clinical-data tenant with the strictest Pod Security level and enough
# quota for one Java application.
module "clinical" {
  source = "../../modules/tenant"

  name         = "clinical"
  owners       = ["clinical-devs"]
  pod_security = "restricted"

  quota = {
    requests_cpu    = "2"
    requests_memory = "3Gi"
    limits_cpu      = "4"
    limits_memory   = "4Gi"
    pods            = 5
  }

  labels = {
    "platform.lab/data-classification" = "phi"
  }
}

locals {
  app_labels = {
    "app.kubernetes.io/name"    = "hapi-fhir"
    "app.kubernetes.io/part-of" = "clinical"
  }
}

resource "kubernetes_deployment_v1" "hapi" {
  metadata {
    name      = "hapi-fhir"
    namespace = module.clinical.namespace
    labels    = local.app_labels
  }

  spec {
    replicas = 1

    selector {
      match_labels = local.app_labels
    }

    template {
      metadata {
        labels = local.app_labels
      }

      spec {
        # Everything the "restricted" Pod Security Standard asks for.
        security_context {
          run_as_non_root = true
          run_as_user     = 65532
          seccomp_profile {
            type = "RuntimeDefault"
          }
        }

        container {
          name  = "hapi"
          image = var.hapi_image

          port {
            name           = "http"
            container_port = 8080
          }

          # In-memory database: fine for a lab, gone on restart.
          # Chapter 11 swaps this for Postgres on RDS.
          env {
            name  = "spring.datasource.url"
            value = "jdbc:h2:mem:hapi"
          }
          env {
            name  = "hapi.fhir.fhir_version"
            value = "R4"
          }
          env {
            name  = "JAVA_TOOL_OPTIONS"
            value = "-XX:MaxRAMPercentage=75"
          }

          resources {
            requests = { cpu = "500m", memory = "1536Mi" }
            limits   = { cpu = "2", memory = "2Gi" }
          }

          # Repeat run_as_non_root here. The provider sends false for any
          # boolean you leave out of a container security_context, and the
          # container's false overrides the pod's true.
          security_context {
            run_as_non_root            = true
            allow_privilege_escalation = false
            capabilities {
              drop = ["ALL"]
            }
          }

          readiness_probe {
            http_get {
              path = "/fhir/metadata"
              port = "http"
            }
            initial_delay_seconds = 30
            period_seconds        = 10
            failure_threshold     = 30
          }

          liveness_probe {
            http_get {
              path = "/fhir/metadata"
              port = "http"
            }
            initial_delay_seconds = 240
            period_seconds        = 20
          }
        }
      }
    }
  }

  timeouts {
    create = "10m"
    update = "10m"
  }
}

resource "kubernetes_service_v1" "hapi" {
  metadata {
    name      = "hapi-fhir"
    namespace = module.clinical.namespace
    labels    = local.app_labels
  }

  spec {
    selector = local.app_labels

    port {
      name        = "http"
      port        = 80
      target_port = "http"
    }
  }
}
