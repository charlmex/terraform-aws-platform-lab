# Module: tenant

Creates one tenant on a Kubernetes cluster: a namespace and the guardrails around it.

| Resource | Purpose |
|---|---|
| Namespace | Labelled with the tenant name and its Pod Security level |
| ResourceQuota | Hard CPU, memory and pod limits for the whole namespace |
| LimitRange | Default requests and limits for containers that set none |
| RoleBinding | `edit` for the owner groups (skipped when `owners` is empty) |
| NetworkPolicies | Deny all ingress, then allow the same tenant and any listed namespaces |

## Usage

```hcl
module "tenant" {
  source = "../../modules/tenant"

  name         = "imaging"
  owners       = ["imaging-devs"]
  pod_security = "restricted"
}
```

## Tests

```bash
terraform -chdir=modules/tenant init
terraform -chdir=modules/tenant test
```

The tests use a mocked kubernetes provider and need no cluster. Chapter 03 explains them.
