variable "github_token" {
  description = "GitHub Personal Access Token with repo administration and secrets permissions"
  type        = string
  sensitive   = true
}

variable "github_owner" {
  description = "GitHub user or organization name where repositories will be created (optional, defaults to token owner)"
  type        = string
  default     = "petrolal"
}

variable "repositories" {
  description = "Map of repositories to create with GitHub Packages publishing and CI/CD configured"
  type = map(object({
    description        = optional(string, "Managed by Terraform with GitHub Packages publishing")
    visibility         = optional(string, "public")
    language           = string # "kotlin", "java", "scala"
    build_tool         = string # "gradle", "maven", "sbt"
    default_branch     = optional(string, "main")
    jdk_version        = optional(string, "21")
    jdk_distribution   = optional(string, "corretto") # e.g. "corretto", "graalvm-community", "temurin"
    topics             = optional(list(string), ["github-packages", "library"])
    has_issues         = optional(bool, true)
    has_projects       = optional(bool, false)
    has_wiki           = optional(bool, false)
    archived           = optional(bool, false)
    license_template   = optional(string, "apache-2.0")
    gitignore_template = optional(string, null)
    auto_init          = optional(bool, true) # false when pushing an existing local history
  }))
  default = {
    "commons-web" = {
      description      = "Foundational Spring Boot auto-configuration library in Kotlin for microservices"
      language         = "kotlin"
      build_tool       = "gradle"
      default_branch   = "master"
      jdk_version      = "21"
      jdk_distribution = "corretto"
      visibility       = "public"
      topics           = ["kotlin", "gradle", "spring-boot", "library", "github-packages"]
    },
    "commons-telegram" = {
      description      = "Spring Boot starter and adapter library in Kotlin for Telegram Bot integration"
      language         = "kotlin"
      build_tool       = "gradle"
      default_branch   = "master"
      jdk_version      = "21"
      jdk_distribution = "corretto"
      visibility       = "public"
      topics           = ["kotlin", "gradle", "spring-boot", "telegram-bot", "library", "github-packages"]
    },
    "TetraVim" = {
      description      = "Neovim configuration and plugins"
      language         = "lua"
      build_tool       = "none"
      default_branch   = "main"
      license_template = "gpl-3.0"
      visibility       = "public"
      topics           = ["neovim", "lua", "dotfiles", "plugin"]
    },
    "ahun-members-service" = {
      description      = "Birthday reminder and members management service for Casa Ahun in Java / Spring Boot"
      language         = "java"
      build_tool       = "gradle"
      default_branch   = "master"
      jdk_version      = "21"
      jdk_distribution = "corretto"
      visibility       = "public"
      topics           = ["java", "gradle", "spring-boot", "microservice", "github-packages"]
    },
    "github-repo-manager" = {
      description    = "A Terraform IaC to implement my github repositories"
      language       = "hcl"
      build_tool     = "none"
      default_branch = "main"
      visibility     = "public"
      topics         = []
    },
    "petrolal" = {
      description    = "Config files for my GitHub profile."
      language       = "markdown"
      build_tool     = "none"
      default_branch = "main"
      visibility     = "public"
      topics         = []
    },
    "ahun-cloud-env" = {
      description    = "Iac with Terraform for casa_ahun GCP account"
      language       = "hcl"
      build_tool     = "none"
      default_branch = "main"
      visibility     = "public"
      topics         = []
    },
    "hell-emacs" = {
      description      = "HELLMACS: Forged in bytecode, tempered in hellfire. An unholy, brutally optimized Emacs distribution engineered to subjugate the JVM. Rip and tear through monolithic runtimes."
      language         = "elisp"
      build_tool       = "none"
      default_branch   = "main"
      license_template = "gpl-3.0"
      visibility       = "public"
      has_wiki         = true
      archived         = true
      topics           = ["emacs", "emacs-distribution", "evil-mode", "jvm", "java", "clojure", "kotlin", "scala", "dotfiles"]
    },
    "inferna-core" = {
      description      = "Biopunk developer environment and Spring Framework tooling core for the IntelliJ Platform."
      language         = "kotlin"
      build_tool       = "none"
      default_branch   = "master"
      license_template = "gpl-3.0"
      visibility       = "public"
      archived         = true
      topics           = []
    },
    "blue-hellfire" = {
      description      = "Fedora Blue Hellfire: a GNOME rice for Fedora Workstation. GNOME Shell/GTK theme, Fish, Starship, a TUI kit and editor themes, all symlinked by one installer."
      language         = "shell"
      build_tool       = "none"
      default_branch   = "main"
      license_template = "gpl-3.0"
      visibility       = "public"
      auto_init        = false
      topics           = ["dotfiles", "fedora", "gnome", "gnome-shell-theme", "gtk-theme", "fish", "starship", "rice"]
    },
    "thymeleaf-landing-boilerplate" = {
      description      = "landing-page-thymeleaf-template-software-boilerplate"
      language         = "java"
      build_tool       = "none"
      default_branch   = "main"
      license_template = "gpl-3.0"
      visibility       = "public"
      auto_init        = false
      topics           = ["gradle", "java", "jbang", "spring-boot", "template", "thymeleaf"]
    },
    "petrolal-skills" = {
      description      = "My personal Claude Code, Codex, and Antigravity skills, hooks, and agents as an installable plugin."
      language         = "markdown"
      build_tool       = "none"
      default_branch   = "main"
      license_template = "mit"
      visibility       = "public"
      auto_init        = false
      topics           = ["claude-code", "codex", "antigravity", "ai-agents", "skills", "plugin"]
    },
    "tarot-ide" = {
      description      = "Arcana Code Environment: an spec-driven, agent-first IDE built as a fork of Code - OSS. BYOA, local-first, zero telemetry."
      language         = "typescript"
      build_tool       = "none"
      default_branch   = "tarot-main"
      license_template = "gpl-3.0"
      visibility       = "public"
      has_wiki         = true
      auto_init        = false
      topics           = ["vscode-fork", "code-oss", "ide", "ai-agents", "spec-driven-development", "agentic-ide", "typescript", "open-vsx"]
    },
    "tarot-ide-rcp" = {
      description      = "Tarot IDE: an Eclipse RCP and OSGi AI dev control plane: a local-first classic Eclipse workbench for spec-driven EARS development, visual DAG workflows and multi-agent BYOA/ACP orchestration, built with Maven Tycho 5 on Java 21."
      language         = "java"
      build_tool       = "none"
      default_branch   = "main"
      license_template = "gpl-3.0"
      visibility       = "public"
      auto_init        = false
      topics           = ["eclipse-rcp", "osgi", "eclipse-plugin", "tycho", "ide", "ai-agents", "spec-driven-development", "java"]
    },
    "interview-copilot" = {
      description      = "Real-time transcription of two audio sources at once (microphone and system loopback) rendered in a Swing overlay, with swappable Vosk and sherpa-onnx speech-to-text engines behind ports."
      language         = "java"
      build_tool       = "none"
      default_branch   = "main"
      license_template = "gpl-3.0"
      visibility       = "public"
      auto_init        = false
      topics           = ["java", "transcription", "speech-to-text", "sherpa-onnx", "vosk", "swing", "overlay", "accessibility"]
    }
  }

  validation {
    condition = alltrue([
      for repo in values(var.repositories) :
      contains(["gradle", "maven", "sbt", "none"], repo.build_tool)
    ])
    error_message = "Each repository build_tool must be one of: gradle, maven, sbt, none."
  }

  validation {
    condition = alltrue([
      for repo in values(var.repositories) :
      contains(["java", "kotlin", "scala", "lua", "hcl", "markdown", "shell", "elisp", "typescript"], repo.language)
    ])
    error_message = "Each repository language must be one of: java, kotlin, scala, lua, hcl, markdown, shell, elisp, typescript."
  }

  validation {
    condition = alltrue([
      for repo in values(var.repositories) :
      contains(["public", "private", "internal"], repo.visibility)
    ])
    error_message = "Each repository visibility must be one of: public, private, internal."
  }

  validation {
    condition = alltrue([
      for repo in values(var.repositories) :
      length(regexall("^[A-Za-z0-9._/-]+$", repo.default_branch)) > 0
    ])
    error_message = "Each repository default_branch must be a valid branch name."
  }
}
