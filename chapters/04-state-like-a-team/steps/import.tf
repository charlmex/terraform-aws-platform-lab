# Someone created this namespace by hand with kubectl. Instead of deleting
# and recreating it, adopt it: Terraform reads the live object into state
# and then manages it like anything else.
import {
  to = module.tenant["legacy-reports"].kubernetes_namespace_v1.this
  id = "legacy-reports"
}
