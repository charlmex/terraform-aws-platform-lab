# Read the cluster details from chapter 01's state file instead of
# copying credentials around. Chapter 04 explains why this is fine for a
# lab and what teams use instead.
data "terraform_remote_state" "cluster" {
  backend = "local"

  config = {
    path = "${path.module}/../01-first-state-file/terraform.tfstate"
  }
}

locals {
  cluster = data.terraform_remote_state.cluster.outputs
}

provider "kubernetes" {
  host                   = local.cluster.endpoint
  client_certificate     = local.cluster.client_certificate
  client_key             = local.cluster.client_key
  cluster_ca_certificate = local.cluster.cluster_ca_certificate
}

provider "helm" {
  kubernetes = {
    host                   = local.cluster.endpoint
    client_certificate     = local.cluster.client_certificate
    client_key             = local.cluster.client_key
    cluster_ca_certificate = local.cluster.cluster_ca_certificate
  }
}
