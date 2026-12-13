# terraform-aws-platform-lab

[![ci](https://github.com/charlmex/terraform-aws-platform-lab/actions/workflows/ci.yml/badge.svg)](https://github.com/charlmex/terraform-aws-platform-lab/actions/workflows/ci.yml)

A step-by-step lab for learning Terraform properly, and then AWS, without a big cloud bill.

It's written for engineers who know Kubernetes but don't use AWS at work. You start with Terraform on your laptop, managing something you already understand (a multi-tenant Kubernetes platform). You practise the AWS APIs against an emulator. Only then do you move to real AWS, with budget alarms first and `terraform destroy` at the end of every session.

Each chapter has the commands to type, why each one is there, and a **Check your work** section. CI runs every chapter's commands, as written, on a fresh cluster for every push, so the instructions stay correct.

A FHIR server (the standard API for health data) runs through the lab: first on kind, then on ECS, then on EKS. You end up with one service deployed three ways, and you can explain the trade-offs between them.

## What you'll build

### Part 1: Terraform locally, for free (€0)

| # | Chapter | What you build |
|---|---|---|
| 00 | [Setup](chapters/00-setup/README.md) | The tools, and how the chapters and CI work |
| 01 | [Your first state file](chapters/01-first-state-file/README.md) | A kind cluster created by Terraform. Plan, apply, destroy, and what state is |
| 02 | [Codify your platform](chapters/02-codify-your-platform/README.md) | A tenant (namespace, quota, RBAC, network policies) and a Helm release, with the kubernetes and helm providers |
| 03 | [Modules and tests](chapters/03-modules-and-tests/README.md) | A reusable `tenant` module, `for_each`, and `terraform test` with mocked providers |
| 04 | [State like a team](chapters/04-state-like-a-team/README.md) | Remote state with locking, `moved` and `import` blocks, and drift |
| 05 | [A healthcare workload](chapters/05-healthcare-workload/README.md) | HAPI FHIR under the `restricted` Pod Security level, and the FHIR API |

### Part 2: AWS APIs without an AWS bill (€0), coming next

| # | Chapter | What you build |
|---|---|---|
| 06 | AWS on LocalStack | S3, IAM, KMS, DynamoDB and SQS against an emulator, with `terraform test` |

### Part 3: Real AWS with guardrails, coming later

| # | Chapter | What you build | Estimated cost |
|---|---|---|---|
| 07 | Account safety first | Root MFA, budget alerts, Cost Anomaly Detection | €0 |
| 08 | No static keys | IAM Identity Center for you, GitHub Actions OIDC for CI | €0 |
| 09 | Remote state on S3 | Versioned, encrypted state bucket with S3 native locking | < €0.10 / month |
| 10 | A VPC you understand | Subnets, routing, security groups, endpoints, and no NAT gateway | ~€0 |
| 11 | ECS Fargate | HAPI FHIR behind an ALB, with RDS Postgres | < €1 per session |
| 12 | EKS | EKS with spot nodes, the `tenant` module again, and ArgoCD | ~€1 per session |
| 13 | Healthcare-grade security | KMS, CloudTrail, policy checks, data residency | < €1 per session |
| 14 | CI/CD for infrastructure | Plan on pull request, apply on merge, cost comments | €0 |

The costs are estimates from AWS list prices for eu-central-1, assuming you destroy at the end of each session. Part 3 should cost about €15–30 in total, which a new account's free-tier credits cover.

## Repository layout

```
chapters/NN-name/   one root module per chapter, each with its own README and state
modules/tenant/     the reusable tenant module, with tests in modules/tenant/tests
scripts/            run-chapter.sh runs a chapter's README commands, as CI does
Makefile            make test, make lint, make chapter N=02, make down
```

## Start here

[Chapter 00: Setup](chapters/00-setup/README.md)
