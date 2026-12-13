# Starting point: one tenant, one module block, state on your laptop.
module "research" {
  source = "../../modules/tenant"

  name   = "research"
  owners = ["research-devs"]
}
