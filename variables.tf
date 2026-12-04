variable "github_token" {
  description = "GitHub Personal Access Token with repo administration and secrets permissions"
  type        = string
  sensitive   = true
}

variable "github_owner" {
  description = "GitHub user or organization name where repositories will be created (optional, defaults to token owner)"
  type        = string
  default     = null
}

variable "maven_central_username" {
  description = "Sonatype / Maven Central Portal token username"
  type        = string
  sensitive   = true
}

variable "maven_central_password" {
  description = "Sonatype / Maven Central Portal token password"
  type        = string
  sensitive   = true
}

variable "signing_key" {
  description = "Optional GPG ASCII-armored or base64 private key. If omitted, it will be automatically extracted from your local GPG keyring during execution."
  type        = string
  sensitive   = true
  default     = null
}

variable "gpg_key_id" {
  description = "Optional specific GPG Key ID or fingerprint to export from local system (e.g. C7A30CAF507B01B9F4BED6C3D79966B7698B8A7D). If omitted, the first secret key on the system is used."
  type        = string
  default     = null
}

variable "signing_password" {
  description = "Passphrase for the GPG private key"
  type        = string
  sensitive   = true
  default     = ""
}

variable "repositories" {
  description = "Map of repositories to create with Maven Central publishing configured"
  type = map(object({
    description        = optional(string, "Managed by Terraform with Maven Central publishing")
    visibility         = optional(string, "public")
    language           = string # "kotlin", "java", "scala"
    build_tool         = string # "gradle", "maven", "sbt"
    default_branch     = optional(string, "main")
    jdk_version        = optional(string, "21")
    jdk_distribution   = optional(string, "corretto") # e.g. "corretto", "graalvm-community", "temurin"
    topics             = optional(list(string), ["maven-central", "library"])
    has_issues         = optional(bool, true)
    has_wiki           = optional(bool, false)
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
      topics           = ["kotlin", "gradle", "spring-boot", "library", "maven-central"]
    },
    "commons-telegram" = {
      description      = "Spring Boot starter and adapter library in Kotlin for Telegram Bot integration"
      language         = "kotlin"
      build_tool       = "gradle"
      default_branch   = "master"
      jdk_version      = "21"
      jdk_distribution = "corretto"
      visibility       = "public"
      topics           = ["kotlin", "gradle", "spring-boot", "telegram-bot", "library", "maven-central"]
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
      topics           = ["java", "gradle", "spring-boot", "microservice", "maven-central"]
    },
    "github-repo-manager" = {
      description    = "A Terraform IaC to implement my github repositories"
      language       = "hcl"
      build_tool     = "none"
      default_branch = "main"
      visibility     = "public"
    },
    "petrolal" = {
      description    = "Config files for my GitHub profile."
      language       = "markdown"
      build_tool     = "none"
      default_branch = "main"
      visibility     = "public"
    },
    "ahun-cloud-env" = {
      description    = "Iac with Terraform for casa_ahun GCP account"
      language       = "hcl"
      build_tool     = "none"
      default_branch = "main"
      visibility     = "public"
    },
    "hell-emacs" = {
      description      = "HELLMACS: Forged in bytecode, tempered in hellfire. An unholy, brutally optimized Emacs distribution engineered to subjugate the JVM. Rip and tear through monolithic runtimes."
      language         = "elisp"
      build_tool       = "none"
      default_branch   = "main"
      license_template = "gpl-3.0"
      visibility       = "public"
      has_wiki         = true
      topics           = ["emacs", "emacs-distribution", "evil-mode", "jvm", "java", "clojure", "kotlin", "scala", "dotfiles"]
    },
    "inferna-core" = {
      description      = "Biopunk developer environment and Spring Framework tooling core for the IntelliJ Platform."
      language         = "kotlin"
      build_tool       = "none"
      default_branch   = "master"
      license_template = "gpl-3.0"
      visibility       = "public"
      topics           = []
    },
    "inferna-dotfiles" = {
      description      = "Inferna GNOME 51 on NixOS — Declarative Flake, real-time 3D GLSL ring, animated 3D Plymouth boot splash, blurred GDM & unified ember workstation rice."
      language         = "nix"
      build_tool       = "none"
      default_branch   = "main"
      license_template = "gpl-3.0"
      visibility       = "public"
      auto_init        = false
      topics           = ["nixos", "nix-flake", "gnome", "wayland", "glsl", "plymouth", "ghostty", "rice", "dotfiles"]
    },
    "tarot-ide" = {
      description      = "Arcana Code Environment — a spec-driven, agent-first IDE built as a fork of Code - OSS. BYOA, local-first, zero telemetry."
      language         = "typescript"
      build_tool       = "none"
      default_branch   = "tarot-main"
      license_template = "gpl-3.0"
      visibility       = "private"
      has_wiki         = true
      auto_init        = false
      topics           = ["vscode-fork", "code-oss", "ide", "ai-agents", "spec-driven-development", "agentic-ide", "typescript", "open-vsx"]
    }
  }

}
