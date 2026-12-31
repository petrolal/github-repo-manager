terraform {
  required_version = ">= 1.7.0"

  # Remote state keeps the resource graph backed up and shared across machines.
  # Run `terraform init -migrate-state` once to move an existing local state.
  cloud {
    organization = "petrolal-org"

    workspaces {
      name = "github-publish-maven"
    }
  }

  required_providers {
    github = {
      source  = "integrations/github"
      version = "~> 6.0"
    }
  }
}

provider "github" {
  token = var.github_token
  owner = var.github_owner
}
