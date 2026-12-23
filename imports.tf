# Declarative imports for existing GitHub repositories
# These allow Terraform to manage existing repositories without recreating them.

import {
  to = github_repository.repos["commons-web"]
  id = "commons-web"
}

import {
  to = github_repository.repos["commons-telegram"]
  id = "commons-telegram"
}

import {
  to = github_repository.repos["ahun-members-service"]
  id = "ahun-members-service"
}

import {
  to = github_repository.repos["github-repo-manager"]
  id = "github-repo-manager"
}

import {
  to = github_repository.repos["petrolal"]
  id = "petrolal"
}

import {
  to = github_repository.repos["ahun-cloud-env"]
  id = "ahun-cloud-env"
}

import {
  to = github_repository.repos["TetraVim"]
  id = "TetraVim"
}

import {
  to = github_repository.repos["hell-emacs"]
  id = "hell-emacs"
}

import {
  to = github_repository.repos["inferna-core"]
  id = "inferna-core"
}

import {
  to = github_repository.repos["tarot-ide"]
  id = "tarot-ide"
}

import {
  to = github_repository.repos["blue-hellfire"]
  id = "inferna-dotfiles"
}

import {
  to = github_repository.repos["thymeleaf-landing-boilerplate"]
  id = "thymeleaf-landing-boilerplate"
}

import {
  to = github_repository.repos["petrolal-skills"]
  id = "petrolal-skills"
}

# Declarative imports for existing tag protection rulesets ("protect-release-tags")
import {
  to = github_repository_ruleset.protect_tags["ahun-cloud-env"]
  id = "ahun-cloud-env:22147711"
}

import {
  to = github_repository_ruleset.protect_tags["thymeleaf-landing-boilerplate"]
  id = "thymeleaf-landing-boilerplate:22507635"
}

import {
  to = github_repository_ruleset.protect_tags["TetraVim"]
  id = "TetraVim:20927694"
}

import {
  to = github_repository_ruleset.protect_tags["petrolal"]
  id = "petrolal:22147712"
}

import {
  to = github_repository_ruleset.protect_tags["hell-emacs"]
  id = "hell-emacs:26642921"
}

import {
  to = github_repository_ruleset.protect_tags["github-repo-manager"]
  id = "github-repo-manager:22147713"
}

import {
  to = github_repository_ruleset.protect_tags["commons-web"]
  id = "commons-web:20927689"
}

import {
  to = github_repository_ruleset.protect_tags["ahun-members-service"]
  id = "ahun-members-service:20927696"
}

import {
  to = github_repository_ruleset.protect_tags["commons-telegram"]
  id = "commons-telegram:20927691"
}

import {
  to = github_repository_ruleset.protect_tags["inferna-core"]
  id = "inferna-core:26642918"
}

import {
  to = github_repository_ruleset.protect_tags["blue-hellfire"]
  id = "inferna-dotfiles:26643990"
}
