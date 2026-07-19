terraform {
  required_version = ">= 1.5.0"

  required_providers {
    # Deployment target for this project (per PROJECT_PROFILE.md) is a Docker
    # container. No specific cloud provider was named in the profile, so no
    # provider is declared yet. When a hosting target is chosen (e.g. a
    # container registry + host such as ECS, Cloud Run, ACI, a VM running
    # Docker, etc.), add the matching provider block here, for example:
    #
    # aws = {
    #   source  = "hashicorp/aws"
    #   version = "~> 5.0"
    # }
  }
}

# provider "aws" {
#   region = var.region
# }

# Resources go here as the project grows. Intentionally empty at scaffold time —
# this pipeline never provisions real infrastructure on your behalf.
#
# Likely first resources for a Dockerized FastAPI monolith, once a hosting
# target is chosen: a container registry (e.g. ECR), a container host/service
# (e.g. ECS service + task definition, or an equivalent on another provider),
# and networking (VPC/security group or platform-managed equivalent).
