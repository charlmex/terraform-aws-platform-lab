# Without this block Terraform would destroy module.research and create
# module.tenant["research"]: a deleted namespace and everything in it.
moved {
  from = module.research
  to   = module.tenant["research"]
}
