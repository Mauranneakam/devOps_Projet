terraform {
  required_version = ">= 1.6, < 2.0"

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "2.38.0"
    }
  }
}

# The cluster root must finish first. Never use the operator's default context.
provider "kubernetes" {
  config_path = abspath("${path.module}/../workshop.kubeconfig")
}

variable "namespace" {
  description = "Isolated Workshop API namespace."
  type        = string
  default     = "dev"

  validation {
    condition     = length(var.namespace) <= 63 && can(regex("^[a-z]([a-z0-9-]*[a-z0-9])?$", var.namespace)) && !startswith(var.namespace, "kube-") && var.namespace != "default"
    error_message = "Use a dedicated DNS label of 1 to 63 characters, excluding default and kube-*."
  }
}

resource "kubernetes_namespace_v1" "workshop" {
  metadata {
    name = var.namespace
    labels = {
      "app.kubernetes.io/part-of"    = "workshop"
      "app.kubernetes.io/managed-by" = "terraform"
    }
  }
}

resource "kubernetes_resource_quota_v1" "workshop" {
  metadata {
    name      = "workshop-budget"
    namespace = kubernetes_namespace_v1.workshop.metadata[0].name
  }

  # Allow the surge pod during a rolling update as well as MySQL.
  spec {
    hard = {
      "pods"             = "8"
      "requests.cpu"     = "2"
      "requests.memory"  = "3Gi"
      "requests.storage" = "2Gi"
    }
  }
}

output "namespace" {
  description = "Namespace for the Kubernetes manifests and smoke tests."
  value       = kubernetes_namespace_v1.workshop.metadata[0].name
}

output "quota_name" {
  description = "ResourceQuota that caps development resource requests."
  value       = kubernetes_resource_quota_v1.workshop.metadata[0].name
}
