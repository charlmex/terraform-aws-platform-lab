variable "name" {
  description = "Tenant name. Used as the namespace name, so it must be a valid DNS label."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?$", var.name))
    error_message = "name must be a DNS label: lowercase letters, digits and '-', at most 63 characters."
  }
}

variable "owners" {
  description = "Groups that get the built-in 'edit' ClusterRole inside the tenant namespace."
  type        = list(string)
  default     = []
}

variable "quota" {
  description = "Hard limits for the whole namespace."
  type = object({
    requests_cpu    = string
    requests_memory = string
    limits_cpu      = string
    limits_memory   = string
    pods            = number
  })
  default = {
    requests_cpu    = "1"
    requests_memory = "1Gi"
    limits_cpu      = "2"
    limits_memory   = "2Gi"
    pods            = 10
  }
}

variable "default_container_limits" {
  description = "Applied by a LimitRange to containers that set no requests or limits."
  type = object({
    request_cpu    = string
    request_memory = string
    limit_cpu      = string
    limit_memory   = string
  })
  default = {
    request_cpu    = "50m"
    request_memory = "64Mi"
    limit_cpu      = "250m"
    limit_memory   = "256Mi"
  }
}

variable "pod_security" {
  description = "Pod Security Standard enforced on the namespace."
  type        = string
  default     = "baseline"

  validation {
    condition     = contains(["privileged", "baseline", "restricted"], var.pod_security)
    error_message = "pod_security must be privileged, baseline or restricted."
  }
}

variable "allow_ingress_from_namespaces" {
  description = "Other namespaces allowed to reach pods in this tenant. Everything else is denied."
  type        = list(string)
  default     = []
}

variable "labels" {
  description = "Extra labels for the namespace, for example cost-centre or data classification."
  type        = map(string)
  default     = {}
}
