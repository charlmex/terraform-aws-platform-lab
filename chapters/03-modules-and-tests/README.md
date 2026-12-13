# Chapter 03: Modules and tests

**Cost: €0.** **Time: about 45 minutes.**

Chapter 02 took about 100 lines for one tenant. Ten tenants would be 1,000 lines of copy-paste, and every fix would have to be made ten times. A **module** turns those 100 lines into something you call with a few inputs. **Tests** let you change the module without breaking every team that uses it.

This is the core of platform engineering with Terraform: you build modules, and other teams consume them.

**Run:**

<!-- ci: skip -->
```bash
cd "$(git rev-parse --show-toplevel)/chapters/03-modules-and-tests"
```

## 1. Read the module

The module lives in [`modules/tenant`](../../modules/tenant). It's the same resources as chapter 02, with the hard-coded values turned into variables:

| File | What's in it |
|---|---|
| `variables.tf` | The module's interface: `name`, `owners`, `quota`, `pod_security`, `allow_ingress_from_namespaces`, `labels`. Typed objects with defaults, and validation on `name` and `pod_security`. |
| `main.tf` | The resources. `count = length(var.owners) > 0 ? 1 : 0` skips the RoleBinding when there are no owners. A `dynamic "from"` block adds one ingress source per allowed namespace. |
| `outputs.tf` | What callers can use: the namespace name and its labels. |
| `tests/tenant.tftest.hcl` | Unit tests. |

Design rule: **a module's variables are its API.** Every variable you add is one more thing callers can get wrong and one more thing you have to support. This module exposes the quota but not the names of the objects it creates. Callers get decisions, not plumbing.

## 2. Run the module's tests

**Run:**

```bash
terraform -chdir=../../modules/tenant init
terraform -chdir=../../modules/tenant test
```

Five tests pass in a few seconds, without a cluster. The test file starts with `mock_provider "kubernetes" {}`, which replaces the real provider with a fake one. Each `run` block does a `plan` and checks `assert` conditions against it. Two runs use `expect_failures` to prove the validation rules reject bad input.

Mocked tests check *your logic*: names, labels, counts, validation. They can't tell you whether Kubernetes accepts the result. That's what applying to the kind cluster is for, and CI does both.

Try breaking it: change `name = "edit"` to `name = "admin"` in the RoleBinding in `modules/tenant/main.tf` and run the tests again. One fails with the message you wrote. Change it back.

## 3. Call the module twice

Open `main.tf` in this chapter:

**Read only.** This is already in `main.tf`. Don't paste it into your terminal.

```hcl
# main.tf (excerpt)
module "tenant" {
  source   = "../../modules/tenant"
  for_each = local.tenants
  name     = each.key
  ...
}
```

`for_each` over a map creates one module instance per entry: `module.tenant["imaging"]` and `module.tenant["patient-portal"]`. Use `for_each` with a map, not `count` with a list. With `count`, removing the first item shifts every other index, and Terraform destroys and recreates tenants that didn't change.

`patient-portal` uses the `restricted` Pod Security level and accepts traffic from `imaging`.

**Run:**

```bash
export KUBECONFIG=~/.kube/tf-lab-config
terraform init
terraform plan
```

`init` now also says `Initializing modules...`. `plan` shows 12 resources, with addresses like `module.tenant["imaging"].kubernetes_namespace_v1.this`.

**Run:**

```bash
terraform apply
```

## Check your work

Both tenants exist, labelled by the module:

**Run:**

```bash
kubectl get namespaces -l platform.lab/tenant
test "$(kubectl get namespaces -l platform.lab/tenant --no-headers | wc -l)" -eq 2
```

The owners group can deploy in its own tenant:

**Run:**

```bash
kubectl auth can-i create deployments -n imaging --as=dev --as-group=imaging-devs
```

But not in the other one:

**Run:**

<!-- ci: expect-fail -->
```bash
kubectl auth can-i create deployments -n patient-portal --as=dev --as-group=imaging-devs
```

`restricted` Pod Security refuses a pod that doesn't declare a security context:

**Run:**

<!-- ci: expect-fail -->
```bash
kubectl -n patient-portal run plain-nginx --image=nginx:1.27 --restart=Never
```

No drift:

**Run:**

```bash
terraform plan -detailed-exitcode
```

## Exercise

Add a third tenant, `lab-results`, with owners `["lab-devs"]` and `pod_security = "restricted"`. Before you apply, predict the plan's numbers. Then remove it again and check that only `lab-results` resources are destroyed.

## Clean up

**Run:**

```bash
terraform destroy
```

## What you learned

- Modules: variables as an API, outputs, and calling one module many times
- `for_each` over a map, and why `count` over a list hurts
- `terraform test` with mocked providers, `assert` and `expect_failures`
- What mocked tests can and can't prove

Next: [Chapter 04: State like a team](../04-state-like-a-team/README.md)
