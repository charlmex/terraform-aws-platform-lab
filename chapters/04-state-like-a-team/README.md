# Chapter 04: State like a team

**Cost: €0.** **Time: about an hour.**

So far every state file has lived on your laptop. That works for one person. With two, it breaks: your teammate has no copy of the state, or they have an old one, and two `apply` runs at the same time corrupt it.

This chapter fixes that with a **remote backend** and **state locking**, then covers the state operations you'll need on real teams: refactoring with `moved`, adopting hand-made resources with `import`, and finding drift.

The backend here is PostgreSQL in a container, because it's free and has locking built in. In chapter 09 you'll do the same with S3, which is what most AWS teams use. The concepts are identical.

**Run:**

<!-- ci: skip -->
```bash
cd "$(git rev-parse --show-toplevel)/chapters/04-state-like-a-team"
```

## 1. Start with local state

`research.tf` creates one tenant with the module from chapter 03:

**Run:**

```bash
export KUBECONFIG=~/.kube/tf-lab-config
terraform init
terraform apply
ls terraform.tfstate
```

## 2. Start a state database

**Run:**

```bash
docker run -d --name tf-state-pg \
  -e POSTGRES_USER=terraform -e POSTGRES_PASSWORD=terraform -e POSTGRES_DB=tfstate \
  -p 5432:5432 postgres:17
until docker exec tf-state-pg pg_isready -U terraform -d tfstate; do sleep 1; done
```

## 3. Migrate the state

Copy the backend configuration into place and read it (`steps/backend.tf`):

**Run:**

```bash
cp steps/backend.tf .
cat backend.tf
```

A `backend` block can't use variables, because Terraform needs the backend before it can evaluate anything else. Teams usually leave the settings that differ per environment out of the block and pass them with `terraform init -backend-config=...`.

Changing the backend needs a new `init`. `-migrate-state` copies your existing state into the new backend. Terraform asks for confirmation:

**Run:**

```bash
terraform init -migrate-state
```

Now the state is in Postgres:

**Run:**

```bash
docker exec tf-state-pg psql -U terraform -d tfstate -c 'select name from lab_ch04.states;'
terraform state list
```

The local `terraform.tfstate` is stale now. Delete it so nobody uses it by mistake:

**Run:**

```bash
rm -f terraform.tfstate terraform.tfstate.backup
terraform plan -detailed-exitcode
```

No changes: Terraform reads the state from Postgres.

## 4. Locking

Every command that can write state takes a lock first, and holds it until it finishes. The pg backend uses a Postgres advisory lock. An `apply` waiting at its "Enter a value" prompt still holds the lock, which makes it easy to see.

Use two terminals. In the first, start an apply that replaces the LimitRange (a harmless change) and **leave it at the prompt**:

**Run in terminal 1:**

<!-- ci: skip -->
```bash
terraform apply -replace='module.research.kubernetes_limit_range_v1.this'
```

The one-terminal version does the same in the background and answers the prompt with nothing after 20 seconds, which cancels it:

**Run:**

```bash
sleep 20 | terraform apply -replace='module.research.kubernetes_limit_range_v1.this' > /dev/null 2>&1 &
sleep 8
```

In the second terminal (or the same one), try to plan while that apply waits:

**Run in terminal 2:**

<!-- ci: expect-fail -->
```bash
terraform plan -lock-timeout=3s
```

`Error acquiring the state lock`, with the lock's ID, who holds it, and since when. In a team this is what stops two pipelines from applying at the same time. Answer `no` in the first terminal, or wait for the background job to give up:

**Run:**

```bash
wait || true
```

If a run crashes and leaves a lock behind, `terraform force-unlock <ID>` removes it. Only use it when you're sure the other run is dead.

## 5. Refactor without destroying: `moved`

The team wants every tenant in one map, like chapter 03. The naive refactor changes the resource addresses from `module.research` to `module.tenant["research"]`. Terraform matches resources by address, so it would plan to **destroy the namespace and create a new one**. Everything inside it would be gone.

A `moved` block tells Terraform the address changed but the object didn't. The new module block needs an `init` first, because Terraform installs every module call, even local ones:

**Run:**

```bash
rm research.tf
cp steps/tenants.tf steps/moved.tf .
cat moved.tf
terraform init
terraform plan -no-color | tee /tmp/ch04-moved.txt | tail -3
grep -q 'has moved to module.tenant\["research"\]' /tmp/ch04-moved.txt
grep -q '0 to add, 0 to change, 0 to destroy' /tmp/ch04-moved.txt
```

Every resource has moved, and nothing is added or destroyed.

**Run:**

```bash
terraform apply
```

Keep `moved` blocks in the code for a while after the refactor, until you're sure every copy of the state has been through an apply. For a module other teams use, keep them for good.

The older way is `terraform state mv`. It works, but it changes state directly, outside code review. `moved` blocks go through a pull request and a plan.

## 6. Adopt a hand-made resource: `import`

Someone created a namespace with kubectl months ago, and workloads run in it:

**Run:**

```bash
kubectl create namespace legacy-reports
```

Add it to the tenant map and import the existing namespace instead of creating a new one:

**Run:**

```bash
cp steps/tenants-with-legacy.tf tenants.tf
cp steps/import.tf .
cat import.tf
terraform plan -no-color | tee /tmp/ch04-import.txt | tail -3
grep -q '1 to import' /tmp/ch04-import.txt
```

The plan imports the namespace, adds the labels the module sets, and creates the quota, policies and RoleBinding around it. Nothing gets deleted.

**Run:**

```bash
terraform apply
kubectl get namespace legacy-reports --show-labels
```

You can delete `import.tf` after the apply. Like `moved`, import blocks go through review. `terraform import` on the command line does the same but changes state with no plan to review.

## 7. Drift

Someone raises a quota by hand to get a deployment out:

**Run:**

```bash
kubectl -n research patch resourcequota tenant-quota --type merge -p '{"spec":{"hard":{"pods":"50"}}}'
```

**Run:**

<!-- ci: expect-fail -->
```bash
terraform plan -detailed-exitcode
```

The plan shows `"pods" = "50" -> "10"`. Now you choose: apply to put the code's value back, or change the code if 50 was the right number. Either way, the code is the source of truth again.

**Run:**

```bash
terraform apply
```

## Check your work

**Run:**

```bash
test "$(kubectl get resourcequota tenant-quota -n research -o jsonpath='{.spec.hard.pods}')" = "10"
terraform state list | grep -q 'module.tenant\["legacy-reports"\].kubernetes_namespace_v1.this'
terraform plan -detailed-exitcode
```

## Clean up

Destroy the tenants, stop the database, and put the chapter's files back the way git has them:

**Run:**

```bash
terraform destroy
docker rm -f tf-state-pg
rm -rf backend.tf moved.tf import.tf tenants.tf .terraform
git checkout -- research.tf
```

## What you learned

- Remote backends, `init -migrate-state`, and why backend blocks can't use variables
- State locking, and when `force-unlock` is safe
- `moved` blocks for refactoring, `import` blocks for adopting existing resources
- Detecting drift, and deciding which side is right

Next: [Chapter 05: A healthcare workload](../05-healthcare-workload/README.md)
