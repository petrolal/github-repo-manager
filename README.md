# GitHub Repository Manager (Terraform)

Terraform automation that provisions and configures GitHub repositories, including:

- Repository creation/import with topics, visibility, license and `.gitignore` templates.
- Vulnerability alerts and a tag protection ruleset for release tags (`v*`).
- Enforced default branch.
- Generated GitHub Actions workflows per build tool:
  - **`.github/workflows/ci.yml`** — build & test on pull requests and branch pushes.
  - **`.github/workflows/deploy.yml`** — build, test, publish to **GitHub Packages** and create a **GitHub Release** on tag push (or manual dispatch).
  - **`.github/scripts/resolve-version.sh`** — shared version resolution helper used by the publish workflow.

Supported build tools: `gradle`, `maven`, `sbt` (or `none` to skip workflow generation).

> Publishing targets **GitHub Packages**. No Maven Central / Sonatype signing is configured.

---

## Layout

| Path | Purpose |
|------|---------|
| `main.tf` | Repositories, default branch, vulnerability alerts, generated files, tag rulesets |
| `variables.tf` | Variable schema (with validation) and the repository inventory |
| `outputs.tf` | Created repositories, workflows and rulesets |
| `imports.tf` | Declarative imports for repositories and rulesets that already exist on GitHub |
| `moved.tf` | Historical resource renames |
| `templates/workflows/ci.yml.tftpl` | CI workflow template (all build tools) |
| `templates/workflows/deploy.yml.tftpl` | Publish & release workflow template (all build tools) |
| `templates/scripts/resolve-version.sh` | Version resolution helper copied into each publishing repo |
| `scripts/sync_hcp_vars.sh` | Inspect/sync `github_token` & `github_owner` into an HCP Terraform workspace |
| `scripts/get_gpg_key.sh` | Optional standalone GPG private key exporter (not used by Terraform) |

---

## Setup

### Option A: HCP Terraform workspace variables (recommended)

Store the two variables in the workspace so no plaintext file lives on disk:

```bash
terraform login
./scripts/sync_hcp_vars.sh --list     # show what is set / missing
./scripts/sync_hcp_vars.sh            # interactively upsert github_token/github_owner
```

### Option B: local `terraform.tfvars` (alternative)

```bash
cp terraform.tfvars.example terraform.tfvars
# edit github_token and repositories
```

`terraform.tfvars` is git-ignored. `terraform.tfvars.example` documents the variable schema.

### Apply

```bash
terraform init
terraform plan
terraform apply
```

---

## Triggering a release

Push a tag to the repository whose workflow was generated:

```bash
git tag v1.0.0
git push origin v1.0.0
```

The `deploy.yml` workflow builds, tests, publishes to GitHub Packages and creates a GitHub
Release. You can also run it manually via **workflow_dispatch** and supply a `version` input.

---

## Safety notes

- `repositories` is a map that **fully replaces** the inventory. Do **not** run
  `terraform plan -var-file=terraform.tfvars.example` against the real workspace — it would
  plan to destroy every known repository.
- Properties of an existing repository are imported via `imports.tf`; keep that file in sync
  when adopting new repositories.
- `license_template` and `gitignore_template` are only materialized by GitHub when
  `auto_init = true`.
- `default_branch` is enforced only for repositories created with `auto_init = true`; for
  other repositories the branch must already exist before Terraform commits generated files.
- Generated files are re-rendered on every apply (`overwrite_on_create = true`); manual edits to
  them will be reverted when Terraform detects a drift.
