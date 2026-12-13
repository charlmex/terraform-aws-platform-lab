output "cluster_name" {
  value = kind_cluster.lab.name
}

output "kubeconfig_path" {
  value = kind_cluster.lab.kubeconfig_path
}

output "endpoint" {
  value = kind_cluster.lab.endpoint
}

# Later chapters read these through terraform_remote_state to configure
# the kubernetes and helm providers. They are credentials, so mark them sensitive.
output "client_certificate" {
  value     = kind_cluster.lab.client_certificate
  sensitive = true
}

output "client_key" {
  value     = kind_cluster.lab.client_key
  sensitive = true
}

output "cluster_ca_certificate" {
  value     = kind_cluster.lab.cluster_ca_certificate
  sensitive = true
}
