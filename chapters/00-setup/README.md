# Chapter 00: Setup

**Cost: €0.** Everything in Part 1 runs on your laptop.

You need six tools. If you already run kind clusters for Kubernetes work, you have most of them.

| Tool | Why | Version used in CI |
|---|---|---|
| Docker | kind runs Kubernetes nodes as containers | any recent |
| kind | the local cluster | v0.33.0 |
| kubectl | to look at what Terraform built | any recent |
| Terraform | the point of this lab | 1.17.x (anything ≥ 1.10 works) |
| tflint | catches mistakes `terraform validate` doesn't | v0.66.0 |
| jq | reads JSON from the FHIR server in chapter 05 | any |

## Install

On macOS with Homebrew:

<!-- ci: skip -->
```bash
brew tap hashicorp/tap
brew install hashicorp/tap/terraform kind kubectl tflint jq
```

On Linux, Terraform comes from HashiCorp's apt or rpm repository (see the [install guide](https://developer.hashicorp.com/terraform/install)), and the others from their GitHub releases.

**Terraform or OpenTofu?** OpenTofu is the open-source fork of Terraform. Everything in Part 1 works with both if you type `tofu` instead of `terraform`. The job ads you're targeting say "Terraform", and the Terraform Associate exam is about Terraform, so this lab uses Terraform.

## Check your work

```bash
docker info --format '{{.ServerVersion}}'
kind version
kubectl version --client
terraform version
tflint --version
jq --version
```

Every command should print a version. If `docker info` fails, start Docker Desktop (or the Docker service) and try again.

## How the chapters work

Each chapter folder has its own `README.md` and its own Terraform code. Each folder is a separate **root module**: Terraform runs in one folder at a time and keeps one state file per folder.

The repo also has a `Makefile`:

<!-- ci: skip -->
```bash
make test            # unit tests for the tenant module, no cluster needed
make lint            # fmt, validate and tflint for every chapter
make chapter N=02    # run a chapter's commands exactly as written
make down            # destroy everything Part 1 created
```

CI runs every chapter's commands, in order, on a fresh kind cluster for every push. If a chapter drifts from what works, the build goes red. `make chapter` is the same script. Use it to catch up if you skip a chapter, but you'll learn more by typing the commands yourself.

Next: [Chapter 01: Your first state file](../01-first-state-file/README.md)
