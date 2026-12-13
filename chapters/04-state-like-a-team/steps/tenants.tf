# Refactor: one map of tenants and a module with for_each, so the next
# team is one line. Same as chapter 03.
locals {
  tenants = {
    research = { owners = ["research-devs"] }
  }
}

module "tenant" {
  source   = "../../modules/tenant"
  for_each = local.tenants

  name   = each.key
  owners = each.value.owners
}
