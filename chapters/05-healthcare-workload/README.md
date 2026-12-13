# Chapter 05: A healthcare workload

**Cost: €0.** **Time: about 45 minutes.** Needs about 3 GB of free memory for the kind cluster.

Time to run something clinical. [HAPI FHIR](https://hapifhir.io/) is the most widely used open-source FHIR server. FHIR is the standard API for health data: patients, observations, imaging studies, medications. Medtech companies like Ambu and Brainlab exchange data with hospitals through FHIR, so "I've deployed and operated a FHIR server" is directly relevant.

You'll deploy HAPI FHIR into a tenant built with your module, under the `restricted` Pod Security level, and store a patient through its API. The same server comes back in Part 3 on ECS (chapter 11) and EKS (chapter 12), so you'll end up with one service deployed three ways.

**Run:**

<!-- ci: skip -->
```bash
cd "$(git rev-parse --show-toplevel)/chapters/05-healthcare-workload"
```

## 1. Read the code

`main.tf` has three parts.

**The tenant.** It's the module from chapter 03 with a bigger quota, because HAPI is a Java application, and an extra label:

**Read only.** This is already in `main.tf`. Don't paste it into your terminal.

```hcl
# main.tf (excerpt)
labels = { "platform.lab/data-classification" = "phi" }
```

PHI is protected health information. Labelling namespaces that hold it costs nothing and lets you write policy against it later: stricter network rules, backup requirements, who can `exec` into pods. Auditors in medtech ask "where does patient data live?", and a label selector answers that.

**The Deployment.** `kubernetes_deployment_v1` is the Terraform version of the YAML you'd normally write. Points worth noticing:

- The image is pinned in `variables.tf`. With `latest`, two applies of the same code can run different software, and the plan wouldn't show it.
- The security contexts are exactly what the `restricted` level requires: non-root user, `RuntimeDefault` seccomp, no privilege escalation, all capabilities dropped. Remove any one of them and the pod is refused.
- `run_as_non_root = true` appears twice, on the pod and on the container. That isn't a mistake. The kubernetes provider sends `false` for any boolean you leave out of a container `security_context` block, and the container's value overrides the pod's. Without the second line, the ReplicaSet can't create a pod, and `terraform apply` sits at `Still creating...` until it times out. When a Deployment won't roll out, `kubectl -n clinical get events` shows the reason. This lab's CI hit exactly this bug while the chapter was being written.
- The database is H2 in memory, so every restart loses the data. That's acceptable for a lab and unacceptable anywhere else. Chapter 11 replaces it with Postgres on RDS.
- The readiness probe calls `/fhir/metadata`, the FHIR capability statement. It allows up to five minutes, because HAPI takes a while to start.

**The Service.** A ClusterIP Service on port 80. Chapter 11 puts a load balancer in front.

## 2. Apply

**Run:**

```bash
export KUBECONFIG=~/.kube/tf-lab-config
terraform init
terraform apply
```

The apply waits until the Deployment is ready. Pulling the image and starting HAPI takes two to four minutes. Meanwhile, in a second terminal:

**Run in terminal 2:**

<!-- ci: skip -->
```bash
kubectl -n clinical get pods -w
```

## 3. Talk FHIR

Forward a local port to the Service:

**Run:**

```bash
kubectl -n clinical port-forward svc/hapi-fhir 8080:80 > /dev/null 2>&1 &
echo $! > /tmp/ch05-port-forward.pid
for i in $(seq 60); do curl -sf http://localhost:8080/fhir/metadata > /dev/null && break; sleep 2; done
```

Ask the server what it supports:

**Run:**

```bash
curl -s http://localhost:8080/fhir/metadata | jq '{software: .software.name, fhirVersion}'
```

Create a patient. FHIR resources are JSON with a `resourceType`:

**Run:**

```bash
curl -s -X POST http://localhost:8080/fhir/Patient \
  -H 'Content-Type: application/fhir+json' \
  -d '{
        "resourceType": "Patient",
        "name": [{ "family": "Lab", "given": ["Terraform"] }],
        "birthDate": "1990-01-01"
      }' | jq '{resourceType, id}'
```

Search for it:

**Run:**

```bash
curl -s 'http://localhost:8080/fhir/Patient?family=Lab' | jq '.total'
```

The patient you just created is test data, but treat this as if it weren't. Everything you'd worry about with real PHI applies: who can reach this API (right now, anyone who can port-forward), whether the data is encrypted at rest (it's in memory), and where the logs go. Chapter 13 goes through these with AWS services.

## Check your work

**Run:**

```bash
test "$(curl -s http://localhost:8080/fhir/metadata | jq -r .fhirVersion)" = "4.0.1"
test "$(curl -s 'http://localhost:8080/fhir/Patient?family=Lab' | jq '.total')" -ge 1
kubectl get namespace clinical -o jsonpath='{.metadata.labels.pod-security\.kubernetes\.io/enforce}' | grep -qx restricted
terraform plan -detailed-exitcode
```

## Clean up Part 1

Stop the port-forward, destroy the workload, and then destroy the cluster from chapter 01:

**Run:**

```bash
kill "$(cat /tmp/ch05-port-forward.pid)"
terraform destroy
cd ../01-first-state-file
terraform destroy
kind get clusters
```

## What you learned in Part 1

- The Terraform loop, state, and reading plans for replacements (01)
- Kubernetes and Helm providers, and stacks that read each other's outputs (02)
- Modules with a small API, `for_each`, and `terraform test` (03)
- Remote state, locking, `moved`, `import` and drift (04)
- Running a regulated workload with your own building blocks (05)

That covers most of the Terraform Associate exam's objectives. If you want the certificate, this is a good point to take it.

Next: Part 2, the AWS APIs on LocalStack (coming soon).
