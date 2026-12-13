terraform {
  required_version = ">= 1.6, < 2.0"

  required_providers {
    kind = {
      source  = "tehcyx/kind"
      version = "0.11.0"
    }
  }
}

provider "kind" {}

variable "cluster_name" {
  description = "Unique name for this Docker-hosted development cluster."
  type        = string
  default     = "workshop-dev"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,38}[a-z0-9]$", var.cluster_name))
    error_message = "Use 2 to 40 lowercase letters, digits or hyphens, starting with a letter and ending with a letter or digit."
  }
}

resource "kind_cluster" "dev" {
  name            = var.cluster_name
  node_image      = "kindest/node:v1.35.0@sha256:452d707d4862f52530247495d180205e029056831160e22870e37e3f6c1ac31f"
  wait_for_ready  = true
  kubeconfig_path = abspath("${path.module}/workshop.kubeconfig")
}

output "cluster_name" {
  description = "Cluster to use with kind load docker-image."
  value       = kind_cluster.dev.name
}

output "kubeconfig_path" {
  description = "Local path for kubectl. Never export the file contents to CI logs."
  value       = kind_cluster.dev.kubeconfig_path
}
