# Chapter 02: Codify your platform

**Cost: €0.** **Time: about 45 minutes.**

You already know how to build a tenant by hand: a namespace, a ResourceQuota, a LimitRange, a RoleBinding and network policies. In this chapter you write that same tenant in Terraform with the `kubernetes` provider, and install an app into it with the `helm` provider.

Doing it for something you already understand means the only new thing is Terraform.

**Run:**

<!-- ci: skip -->
```bash
cd "$(git rev-parse --show-toplevel)/chapters/02-codify-your-platform"
```

## 1. How this folder finds the cluster

Open `providers.tf`. Instead of pointing at a kubeconfig, it reads chapter 01's outputs:

**Read only.** This is already in `providers.tf`. Don't paste it into your terminal.

```hcl
# providers.tf (excerpt)
data "terraform_remote_state" "cluster" {
  backend = "local"
  config  = { path = "${path.module}/../01-first-state-file/terraform.tfstate" }
}
```

A **data source** reads something that already exists and never changes it. `terraform_remote_state` reads another root module's outputs. This is how separate stacks talk: the "network" stack exports subnet IDs, the "cluster" stack reads them.

It also means this folder needs read access to chapter 01's *entire* state, secrets included. Real teams often publish only what's needed instead (an SSM parameter, a tagged lookup). You'll see that trade-off again in Part 3.

## 2. Read the tenant

`tenant.tf` is a plain translation of the YAML you'd write by hand. Three things differ from YAML:

- **References instead of strings.** `namespace = kubernetes_namespace_v1.team_a.metadata[0].name` doesn't just repeat "team-a". It tells Terraform the quota depends on the namespace, so the namespace is created first and deleted last. You never write the order yourself.
- **`_v1` resource names.** `kubernetes_namespace_v1` pins the Kubernetes API version. The unversioned names are older aliases. Use `_v1`.
- **The RoleBinding's group doesn't need to exist.** Kubernetes has no group objects. Group names come from whoever authenticates users: client certificates on kind, Keycloak groups on your Rancher clusters.

`app.tf` installs [podinfo](https://github.com/stefanprodan/podinfo) from an OCI registry with `helm_release`. Note the `depends_on`: the quota has to exist before any pod is admitted, but nothing in the release *references* the quota, so Terraform can't infer the order. `depends_on` is the escape hatch for exactly that case. Use it rarely.

## 3. Plan and apply

**Run:**

```bash
export KUBECONFIG=~/.kube/tf-lab-config
terraform init
terraform plan
```

`Plan: 7 to add`: six tenant objects and one Helm release.

**Run:**

```bash
terraform apply
```

## 4. Look at what you built

**Run:**

```bash
kubectl get namespace team-a --show-labels
kubectl -n team-a get resourcequota,limitrange,rolebinding,networkpolicy
kubectl -n team-a get pods
```

The quota shows usage next to its limits. Two podinfo pods count against it.

## 5. Drift: someone uses kubectl

Someone "fixes" a problem by deleting a network policy:

**Run:**

```bash
kubectl -n team-a delete networkpolicy default-deny-ingress
```

Terraform's state still says the policy exists. `plan` compares state with the real cluster, finds the difference, and proposes to put it back:

**Run:**

<!-- ci: expect-fail -->
```bash
terraform plan -detailed-exitcode
```

Exit code 2 means "changes needed". That counts as a failure for a shell, which is why the block above is marked to fail. A scheduled CI job that runs this is a cheap drift detector.

**Run:**

```bash
terraform apply
kubectl -n team-a get networkpolicy default-deny-ingress
```

Terraform only knows about objects in its state. If someone *adds* a network policy by hand, `plan` won't see it. Drift detection covers what you manage, nothing else.

## Check your work

podinfo answers from inside the tenant:

**Run:**

```bash
kubectl -n team-a run curl-inside --rm -i --restart=Never --image=curlimages/curl:8.11.1 \
  -- curl -s -m 5 http://podinfo.team-a:9898/healthz
```

And the default-deny policy blocks the same request from another namespace:

**Run:**

<!-- ci: expect-fail -->
```bash
kubectl -n default run curl-outside --rm -i --restart=Never --image=curlimages/curl:8.11.1 \
  -- curl -s -m 5 http://podinfo.team-a:9898/healthz
```

The code matches the cluster:

**Run:**

```bash
terraform plan -detailed-exitcode
```

## Clean up

The next chapter builds tenants with a module, so remove this one. The cluster from chapter 01 stays.

**Run:**

```bash
terraform destroy
```

## What you learned

- The `kubernetes` and `helm` providers, configured from another stack's outputs
- Data sources and `terraform_remote_state`, and what they cost you in access
- Implicit dependencies from references, and `depends_on` for the rest
- Drift: what `plan` catches, and what it can't

Next: [Chapter 03: Modules and tests](../03-modules-and-tests/README.md)
