locals {
  # One entry per tenant. Adding a team is one more entry here.
  tenants = {
    imaging = {
      owners       = ["imaging-devs"]
      pod_security = "baseline"
      allow_from   = []
    }
    patient-portal = {
      owners       = ["portal-devs"]
      pod_security = "restricted"
      allow_from   = ["imaging"]
    }
  }
}

module "tenant" {
  source   = "../../modules/tenant"
  for_each = local.tenants

  name                          = each.key
  owners                        = each.value.owners
  pod_security                  = each.value.pod_security
  allow_ingress_from_namespaces = each.value.allow_from
}
