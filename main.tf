# 1. Create GitHub Repositories
resource "github_repository" "repos" {
  for_each = var.repositories

  name        = each.key
  description = each.value.description
  visibility  = each.value.visibility
  topics      = each.value.topics

  has_issues   = each.value.has_issues
  has_projects = false
  has_wiki     = each.value.has_wiki
  archived     = each.value.archived

  auto_init        = each.value.auto_init
  license_template = each.value.license_template
  gitignore_template = each.value.gitignore_template != null ? each.value.gitignore_template : (
    each.value.language == "scala" ? "Scala" : (
      each.value.language == "kotlin" ? "Kotlin" : (
        each.value.language == "java" ? "Java" : (
          each.value.language == "lua" ? "Lua" : null
        )
      )
    )
  )
}

resource "github_repository_vulnerability_alerts" "alerts" {
  for_each   = var.repositories
  repository = github_repository.repos[each.key].name
}

# 2. Add GitHub Actions CI/CD Deployment Workflow File to each repository (Tag-driven release)
resource "github_repository_file" "workflow" {
  for_each = { for k, v in var.repositories : k => v if v.build_tool != "none" && !v.archived }

  repository = github_repository.repos[each.key].name
  branch     = each.value.default_branch
  file       = ".github/workflows/deploy.yml"
  content = templatefile("${path.module}/templates/workflows/${each.value.build_tool}.yml.tftpl", {
    language         = each.value.language
    build_tool       = each.value.build_tool
    jdk_version      = each.value.jdk_version
    jdk_distribution = each.value.jdk_distribution
  })
  commit_message      = "ci: add GitHub Actions workflow for GitHub Packages publish and release [skip ci]"
  commit_author       = "Terraform"
  commit_email        = "terraform@example.com"
  overwrite_on_create = true

  depends_on = [github_repository.repos]
}

# 3. Add GitHub Actions Standard CI Workflow File to each repository (PR and branch verification)
resource "github_repository_file" "ci_workflow" {
  for_each = { for k, v in var.repositories : k => v if v.build_tool != "none" && !v.archived }

  repository = github_repository.repos[each.key].name
  branch     = each.value.default_branch
  file       = ".github/workflows/ci.yml"
  content = templatefile("${path.module}/templates/workflows/ci_${each.value.build_tool}.yml.tftpl", {
    language         = each.value.language
    build_tool       = each.value.build_tool
    jdk_version      = each.value.jdk_version
    jdk_distribution = each.value.jdk_distribution
  })
  commit_message      = "ci: add standard CI verification workflow [skip ci]"
  commit_author       = "Terraform"
  commit_email        = "terraform@example.com"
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
