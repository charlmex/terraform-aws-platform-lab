variable "cluster_name" {
  description = "Name of the kind cluster. The kubectl context will be kind-<name>."
  type        = string
  default     = "tf-lab"
}

variable "kubeconfig_path" {
  description = "Where to write the kubeconfig. A separate file keeps your work kubeconfig untouched."
  type        = string
  default     = "~/.kube/tf-lab-config"
}

variable "worker_count" {
  description = "Number of worker nodes next to the control plane."
  type        = number
  default     = 1

  validation {
    condition     = var.worker_count >= 1 && var.worker_count <= 3
    error_message = "worker_count must be between 1 and 3. This is a laptop, not a data centre."
  }
}
