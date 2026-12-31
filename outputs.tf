output "created_repositories" {
  description = "Map of created GitHub repositories with their details"
  value = {
    for name, repo in github_repository.repos : name => {
      id         = repo.id
      html_url   = repo.html_url
      ssh_clone  = repo.ssh_clone_url
      http_clone = repo.http_clone_url
      visibility = repo.visibility
    }
  }
}

output "configured_workflows" {
  description = "Publish workflows configured per repository"
  value = {
    for name, file in github_repository_file.workflow : name => file.file
  }
}

output "configured_ci_workflows" {
  description = "CI workflows configured per repository"
  value = {
    for name, file in github_repository_file.ci_workflow : name => file.file
  }
}

output "protected_rulesets" {
  description = "Release tag protection rulesets per repository"
  value = {
    for name, ruleset in github_repository_ruleset.protect_tags : name => ruleset.id
  }
}
