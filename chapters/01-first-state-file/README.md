# Chapter 01: Your first state file

**Cost: €0.** **Time: about 30 minutes.**

You'll create a kind cluster with Terraform instead of `kind create cluster`. The cluster is a means to an end. What this chapter is really about is the loop you'll use in every chapter after it: **write → plan → apply → inspect state → destroy**.

**Run:**

<!-- ci: skip -->
```bash
cd "$(git rev-parse --show-toplevel)/chapters/01-first-state-file"
```

## 1. Read the code first

There are four files. Terraform reads every `.tf` file in the folder as one configuration, so the file names are only a convention:

- `versions.tf` sets which Terraform version and which **providers** this code needs. A provider is a plugin that knows how to talk to one API. Here that's `tehcyx/kind`, which talks to Docker to create kind clusters.
- `variables.tf` holds the inputs: cluster name, kubeconfig path, worker count. `worker_count` has a `validation` block, so a bad value fails before anything is created.
- `main.tf` holds one resource, `kind_cluster.lab`. The `dynamic "node"` block repeats the `node` block once per worker. This is the pattern for repeated nested blocks.
- `outputs.tf` holds the values other code can read later: the endpoint and the client certificates. Chapter 02 uses them.

The kubeconfig goes to `~/.kube/tf-lab-config`, not `~/.kube/config`. That keeps your work contexts (RKE2, Rancher) out of reach of anything this lab does.

## 2. init: download providers

**Run:**

```bash
terraform init
```

`init` reads `versions.tf`, downloads the kind provider into `.terraform/`, and writes `.terraform.lock.hcl`. The lock file records the exact provider version and its checksums, so the next `init` (yours, a teammate's, CI's) gets byte-for-byte the same plugin.

In a real team repo **you commit the lock file**. This lab doesn't, because every chapter is a throwaway folder and a lock made on Linux would fail checksum checks on your Mac. That's the only reason.

## 3. plan: see what would happen

**Run:**

```bash
terraform plan
```

Read the output from the bottom: `Plan: 1 to add, 0 to change, 0 to destroy.` Above that, every attribute Terraform will set is listed. `(known after apply)` means the value only exists once the resource does, for example the API endpoint with its random port.

`plan` changes nothing. It's safe to run as often as you like, and that's the habit to build. In a team, the plan is what gets reviewed in the pull request.

## 4. apply: make it real

**Run:**

```bash
terraform apply
```

Terraform shows the same plan again and waits for you to type `yes`. It takes about a minute.

**Run:**

```bash
export KUBECONFIG=~/.kube/tf-lab-config
kubectl wait --for=condition=Ready nodes --all --timeout=180s
kubectl get nodes
```

You should see one control-plane node and one worker, both `Ready`. `wait_for_ready = true` makes Terraform wait for the control plane only, so the worker can need a few more seconds.

## 5. The state file

Terraform now has a file called `terraform.tfstate` in this folder. It's how Terraform knows that `kind_cluster.lab` in your code is *that* cluster in Docker.

**Run:**

```bash
terraform state list
terraform state show kind_cluster.lab | head -20
```

Three things to know about state from day one:

1. **It holds secrets.** Open `terraform.tfstate` and look for `client_key`: it's in plain text. `sensitive = true` in `outputs.tf` only hides values in the terminal, not in the file. This is why state never goes into git (see `.gitignore`), and why chapter 09 encrypts it in S3.
2. **Never edit it by hand.** Use `terraform state mv`, `rm` and `import`, and `moved` and `import` blocks. Chapter 04 covers all of them.
3. **One state file per root module.** Each chapter folder has its own. A big blast radius in one state file is the most common Terraform mistake in real companies.

**Run:**

```bash
terraform output
terraform output -raw endpoint
```

## 6. Change something

Try asking for two workers:

**Run:**

```bash
terraform plan -var worker_count=2 -no-color | tee /tmp/ch01-plan.txt | tail -5
grep -q "must be replaced" /tmp/ch01-plan.txt
```

Search the full output for `# forces replacement`. kind can't add a node to a running cluster, so the provider marks `kind_config` as "forces replacement": Terraform will **destroy the cluster and create a new one**. On a kind cluster that costs a minute. On a production database it's an outage. Reading plans for `must be replaced` is the most important review skill in Terraform.

Now try a value the validation rule refuses:

**Run:**

<!-- ci: expect-fail -->
```bash
terraform plan -var worker_count=10
```

The error comes from your `validation` block, before any API is called.

## 7. Destroy and rebuild

**Run:**

```bash
terraform destroy
kind get clusters
```

`kind get clusters` no longer lists `tf-lab`. Now bring it back, because the next chapters need it:

**Run:**

```bash
terraform apply
```

That's the whole point of infrastructure as code: rebuilding is one command, so you can stop being afraid of deleting things. In Part 3 you'll do exactly this with real AWS resources, so they only cost money while you're using them.

## Check your work

**Run:**

```bash
export KUBECONFIG=~/.kube/tf-lab-config
kubectl wait --for=condition=Ready nodes --all --timeout=180s
test "$(kubectl get nodes --no-headers | grep -c ' Ready')" -eq 2
terraform plan -detailed-exitcode
```

`-detailed-exitcode` returns 0 when the code and the real world match, 2 when there are changes to make, and 1 on errors. CI uses it to detect drift, and so will you.

## What you learned

- `init`, `plan`, `apply`, `destroy`, and what each one touches
- Variables with validation, outputs, and `dynamic` blocks
- The state file holds secrets, is never edited by hand, and has one copy per root module
- How to spot "forces replacement" in a plan before it hurts

Next: [Chapter 02: Codify your platform](../02-codify-your-platform/README.md)
