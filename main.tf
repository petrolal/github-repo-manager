locals {
  # Repositories that get generated GitHub Actions workflows.
  publishing_repos = {
    for name, repo in var.repositories : name => repo
    if repo.build_tool != "none" && !repo.archived
  }

  # GitHub .gitignore template names, keyed by language.
  gitignore_templates = {
    kotlin = "Kotlin"
    java   = "Java"
    scala  = "Scala"
    lua    = "Lua"
    hcl    = "Terraform"
  }

  # Version used when a publish workflow runs without a tag (e.g. workflow_dispatch).
  fallback_versions = {
    sbt = "0.1.0-SNAPSHOT"
  }

  # Variables shared by every generated workflow template.
  workflow_template_vars = {
    for name, repo in local.publishing_repos : name => {
      language         = repo.language
      build_tool       = repo.build_tool
      jdk_version      = repo.jdk_version
      jdk_distribution = repo.jdk_distribution
      default_branch   = repo.default_branch
      fallback_version = lookup(local.fallback_versions, repo.build_tool, "0.1.0")
    }
  }
}

check "version_script_present" {
  assert {
    condition     = fileexists("${path.module}/templates/scripts/resolve-version.sh")
    error_message = "Missing .github/scripts/resolve-version.sh template."
  }
}

# 1. Create GitHub Repositories
resource "github_repository" "repos" {
  for_each = var.repositories

  name        = each.key
  description = each.value.description
  visibility  = each.value.visibility
  topics      = each.value.topics

  has_issues   = each.value.has_issues
  has_projects = each.value.has_projects
  has_wiki     = each.value.has_wiki
  archived     = each.value.archived

  auto_init          = each.value.auto_init
  license_template   = each.value.license_template
  gitignore_template = each.value.gitignore_template != null ? each.value.gitignore_template : lookup(local.gitignore_templates, each.value.language, null)
}

# 1b. Enforce the configured default branch for initialized repositories.
resource "github_branch_default" "default" {
  for_each = {
    for name, repo in var.repositories : name => repo
    if repo.auto_init && !repo.archived
  }

  repository = github_repository.repos[each.key].name
  branch     = each.value.default_branch

  depends_on = [github_repository.repos]
}

resource "github_repository_vulnerability_alerts" "alerts" {
  for_each = {
    for name, repo in var.repositories : name => repo
    if !repo.archived
  }

  repository = github_repository.repos[each.key].name
}

# 2. Add GitHub Actions CI/CD Deployment Workflow File to each repository (Tag-driven release)
resource "github_repository_file" "workflow" {
  for_each = local.publishing_repos

  repository = github_repository.repos[each.key].name
  branch     = each.value.default_branch
  file       = ".github/workflows/deploy.yml"
  content = templatefile("${path.module}/templates/workflows/deploy.yml.tftpl",
    local.workflow_template_vars[each.key]
  )

  commit_message      = "ci: add GitHub Actions workflow for GitHub Packages publish and release [skip ci]"
  commit_author       = "github-actions[bot]"
  commit_email        = "41898282+github-actions[bot]@users.noreply.github.com"
  overwrite_on_create = true

  depends_on = [github_repository.repos]
}

# 3. Add GitHub Actions Standard CI Workflow File to each repository (PR and branch verification)
resource "github_repository_file" "ci_workflow" {
  for_each = local.publishing_repos

  repository = github_repository.repos[each.key].name
  branch     = each.value.default_branch
  file       = ".github/workflows/ci.yml"
  content = templatefile("${path.module}/templates/workflows/ci.yml.tftpl",
    local.workflow_template_vars[each.key]
  )

  commit_message      = "ci: add standard CI verification workflow [skip ci]"
  commit_author       = "github-actions[bot]"
  commit_email        = "41898282+github-actions[bot]@users.noreply.github.com"
  overwrite_on_create = true

  depends_on = [github_repository.repos]
}

# 3b. Ship the shared version-resolution helper used by the publish workflow.
resource "github_repository_file" "version_script" {
  for_each = local.publishing_repos

  repository = github_repository.repos[each.key].name
  branch     = each.value.default_branch
  file       = ".github/scripts/resolve-version.sh"
  content    = file("${path.module}/templates/scripts/resolve-version.sh")

  commit_message      = "ci: add shared version resolution helper [skip ci]"
  commit_author       = "github-actions[bot]"
  commit_email        = "41898282+github-actions[bot]@users.noreply.github.com"
  overwrite_on_create = true

  depends_on = [github_repository.repos]
}

# 4. Tag Protection Ruleset to prevent deletion or overwriting of release tags (v*)
resource "github_repository_ruleset" "protect_tags" {
  for_each = var.repositories

  name        = "protect-release-tags"
  repository  = github_repository.repos[each.key].name
  target      = "tag"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["refs/tags/v*"]
      exclude = []
    }
  }

  rules {
    deletion = true
    update   = true
  }

  depends_on = [github_repository.repos]
}
