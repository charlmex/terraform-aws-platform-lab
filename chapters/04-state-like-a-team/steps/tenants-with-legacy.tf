locals {
  tenants = {
    research       = { owners = ["research-devs"] }
    legacy-reports = { owners = ["reports-devs"] }
  }
}

module "tenant" {
  source   = "../../modules/tenant"
  for_each = local.tenants

  name   = each.key
  owners = each.value.owners
}
