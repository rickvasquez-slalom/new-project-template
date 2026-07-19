terraform {
  required_version = ">= 1.5.0"

  required_providers {
    # {{PROVIDER}} = {
    #   source  = "{{PROVIDER_SOURCE}}"
    #   version = "{{PROVIDER_VERSION}}"
    # }
  }
}

# provider "{{PROVIDER}}" {
#   region = var.region
# }

# Resources go here as the project grows. Intentionally empty at scaffold time —
# this pipeline never provisions real infrastructure on your behalf.
