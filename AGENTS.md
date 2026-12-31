## github-repo-manager

Terraform automation that provisions and configures GitHub repositories with generated CI/CD
pipelines (Gradle, Maven, SBT) that publish to **GitHub Packages** and create **GitHub
Releases** on tag push (`v*`).

## Policy

- Never commit `terraform.tfvars`, `.env*`, or private key material (`*.asc`, `*.gpg`, `secring.*`).
- Keep `terraform.tfvars.example` in sync with the variable schema in `variables.tf`; it is the
  canonical template for new configuration keys.
- Secrets belong in HCP Terraform workspace variables (see `scripts/sync_hcp_vars.sh`) or a
  local, git-ignored `terraform.tfvars` — never in HCL.

## Where things are

- Core repository, branch, secrets-free file & ruleset provisioning: `main.tf`
- Variables, validation and the repository inventory: `variables.tf`
- CI/CD workflow templates: `templates/workflows/` (`ci.yml.tftpl`, `deploy.yml.tftpl`)
- Shared version-resolution helper shipped to publishing repos: `templates/scripts/resolve-version.sh`
- HCP Terraform variable sync: `scripts/sync_hcp_vars.sh`
- Optional standalone GPG key export utility: `scripts/get_gpg_key.sh`

## Running and verifying

- Format and validate before applying: `terraform fmt -check -recursive` and `terraform validate`.
- Preview changes with the real configuration: `terraform plan`.
- Do **not** run `terraform plan -var-file=terraform.tfvars.example` against the real state:
  `repositories` is a full-replacement map, so the example inventory would plan to destroy real
  repositories.

## Known pitfalls

- `repositories` replaces the whole inventory; new keys must also be imported in `imports.tf` if
  the repository already exists on GitHub.
- `default_branch` is only enforced for repositories with `auto_init = true`; otherwise the branch
  must already exist before Terraform commits generated workflow files.
- `license_template` and `gitignore_template` only take effect with `auto_init = true`.
- Generated files (`ci.yml`, `deploy.yml`, `resolve-version.sh`) are committed with `[skip ci]` by
  `github-actions[bot]` and re-rendered on apply; manual edits to them will be reverted.
- `github_repository_file` has no `overwrite` attribute in provider v6 — re-rendering is driven by
  `content` changing, and `overwrite_on_create` only covers the initial create.
