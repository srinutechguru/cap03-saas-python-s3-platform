locals {
  environments = toset(["dev", "qa", "perf", "uat", "pre-prod", "prod"])
}

resource "kubernetes_namespace" "cap03_envs" {
  for_each = local.environments

  metadata {
    name = "cap03-${each.key}"
    labels = {
      project     = "cap03-saas-s3"
      environment = each.key
      managed-by  = "terraform"
      owner       = "srinutechguru"
    }
  }
}
