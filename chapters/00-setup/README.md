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

### macOS

With Homebrew:

**Run:**

<!-- ci: skip -->
```bash
brew tap hashicorp/tap
brew install hashicorp/tap/terraform kind kubectl tflint jq
```

Install [Docker Desktop](https://docs.docker.com/desktop/setup/install/mac-install/) separately.

### Ubuntu, Debian or WSL

These commands work on Ubuntu 22.04 and later, including Ubuntu on WSL 2. They work out your CPU architecture (`amd64` or `arm64`) themselves.

Basic packages, including jq and unzip:

**Run:**

<!-- ci: skip -->
```bash
sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg unzip jq
ARCH="$(dpkg --print-architecture)"
```

**Docker.** On WSL, the simplest route is [Docker Desktop for Windows](https://docs.docker.com/desktop/features/wsl/) with WSL integration turned on for your Ubuntu distro. Skip this block if you do that. Otherwise, install Docker Engine from Docker's apt repository:

**Run:**

<!-- ci: skip -->
```bash
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
echo "deb [arch=${ARCH} signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}") stable" \
  | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io
sudo usermod -aG docker "$USER"
```

Log out and back in (on WSL: `wsl --shutdown` from Windows, then reopen Ubuntu) so the `docker` group applies. On Debian, replace `ubuntu` with `debian` in both URLs.

**Terraform**, from HashiCorp's apt repository:

**Run:**

<!-- ci: skip -->
```bash
curl -fsSL https://apt.releases.hashicorp.com/gpg \
  | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [arch=${ARCH} signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}") main" \
  | sudo tee /etc/apt/sources.list.d/hashicorp.list > /dev/null
sudo apt-get update
sudo apt-get install -y terraform
```

**kind, kubectl and tflint**, from their official release downloads. Use the GitHub release for tflint, not the snap package, which isn't published by the tflint maintainers.

**Run:**

<!-- ci: skip -->
```bash
cd /tmp

curl -fsSLo kind "https://github.com/kubernetes-sigs/kind/releases/download/v0.33.0/kind-linux-${ARCH}"
sudo install -m 0755 kind /usr/local/bin/kind

curl -fsSLo kubectl "https://dl.k8s.io/release/$(curl -fsSL https://dl.k8s.io/release/stable.txt)/bin/linux/${ARCH}/kubectl"
sudo install -m 0755 kubectl /usr/local/bin/kubectl

curl -fsSLo tflint.zip "https://github.com/terraform-linters/tflint/releases/download/v0.66.0/tflint_linux_${ARCH}.zip"
unzip -o tflint.zip tflint
sudo install -m 0755 tflint /usr/local/bin/tflint

rm -f kind kubectl tflint tflint.zip
cd -
```

**WSL memory.** WSL 2 gets half your laptop's memory by default. Chapter 05 needs about 3 GB free inside the kind cluster. If pods get stuck in `Pending`, raise the limit in `%UserProfile%\.wslconfig` on Windows (for example `[wsl2]` and `memory=8GB` on the next line), then run `wsl --shutdown`.

### Other Linux distributions

Terraform comes from HashiCorp's rpm repository (see the [install guide](https://developer.hashicorp.com/terraform/install)). kind, kubectl and tflint use the same downloads as above.

**Terraform or OpenTofu?** OpenTofu is the open-source fork of Terraform. Everything in Part 1 works with both if you type `tofu` instead of `terraform`. The job ads you're targeting say "Terraform", and the Terraform Associate exam is about Terraform, so this lab uses Terraform.

## Check your work

**Run:**

```bash
docker info --format '{{.ServerVersion}}'
kind version
kubectl version --client
terraform version
tflint --version
jq --version
```

Every command should print a version. If `docker info` fails, start Docker Desktop (or the Docker service) and try again.

## How to read the chapters

The chapters contain two kinds of code, and they look different on purpose:

- **Run:** above a `bash` block means type or paste it into your terminal. Every chapter starts with a `cd` into its folder, and the `cd` works from anywhere inside the repo.
- **Read only** above an `hcl` block means it's an excerpt of a `.tf` file that's already in the chapter folder. The first line names the file. Don't paste it into your terminal: bash doesn't understand Terraform. Open the file in your editor instead, and read the excerpt there in context.

You never need to copy HCL out of a README in Part 1. Terraform reads the `.tf` files in the folder you run it from.

## How the chapters work

Each chapter folder has its own `README.md` and its own Terraform code. Each folder is a separate **root module**: Terraform runs in one folder at a time and keeps one state file per folder.

The repo also has a `Makefile`:

**Run:**

<!-- ci: skip -->
```bash
make test            # unit tests for the tenant module, no cluster needed
make lint            # fmt, validate and tflint for every chapter
make chapter N=02    # run a chapter's commands exactly as written
make down            # destroy everything Part 1 created
```

CI runs every chapter's commands, in order, on a fresh kind cluster for every push. If a chapter drifts from what works, the build goes red. `make chapter` is the same script. Use it to catch up if you skip a chapter, but you'll learn more by typing the commands yourself.

Next: [Chapter 01: Your first state file](../01-first-state-file/README.md)
