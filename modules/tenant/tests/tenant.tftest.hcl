# Unit tests for the tenant module. They run against a mocked provider,
# so they need no cluster and finish in seconds: run them with
#   terraform -chdir=modules/tenant test

mock_provider "kubernetes" {}

variables {
  name   = "team-a"
  owners = ["team-a-devs"]
}

run "namespace_gets_tenant_labels" {
  command = plan

  assert {
    condition     = kubernetes_namespace_v1.this.metadata[0].name == "team-a"
    error_message = "Namespace should be named after the tenant."
  }

  assert {
    condition     = kubernetes_namespace_v1.this.metadata[0].labels["platform.lab/tenant"] == "team-a"
    error_message = "Namespace should carry the platform.lab/tenant label."
  }

  assert {
    condition     = kubernetes_namespace_v1.this.metadata[0].labels["pod-security.kubernetes.io/enforce"] == "baseline"
    error_message = "Pod Security should default to baseline."
  }
}

run "owners_get_edit_role" {
  command = plan

  assert {
    condition     = length(kubernetes_role_binding_v1.owners) == 1
    error_message = "One RoleBinding expected when owners are set."
  }

  assert {
    condition     = kubernetes_role_binding_v1.owners[0].role_ref[0].name == "edit"
    error_message = "Owners should get the edit ClusterRole, not admin."
  }
}

run "no_owners_no_rolebinding" {
  command = plan

  variables {
    owners = []
  }

  assert {
    condition     = length(kubernetes_role_binding_v1.owners) == 0
    error_message = "No RoleBinding expected when owners is empty."
  }
}

run "rejects_invalid_name" {
  command = plan

  variables {
    name = "Team_A"
  }

  expect_failures = [var.name]
}

run "rejects_unknown_pod_security_level" {
  command = plan

  variables {
    pod_security = "strict"
  }

  expect_failures = [var.pod_security]
}
