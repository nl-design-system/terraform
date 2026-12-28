resource "github_repository" "theme-wizard" {
  name                        = "theme-wizard"
  description                 = "Theme Wizard met hulpmiddelen om een toegankelijke huisstijl te maken."
  allow_merge_commit          = false
  allow_rebase_merge          = true
  allow_squash_merge          = true
  allow_auto_merge            = true
  delete_branch_on_merge      = true
  has_issues                  = true
  has_projects                = true
  has_wiki                    = false
  has_discussions             = true
  homepage_url                = "https://theme-wizard.nl-design-system-community.nl/"
  squash_merge_commit_title   = "PR_TITLE"
  squash_merge_commit_message = "PR_BODY"
  topics                      = ["nl-design-system"]

  template {
    include_all_branches = false
    owner                = "nl-design-system"
    repository           = "example"
  }

  security_and_analysis {
    secret_scanning {
      status = "enabled"
    }
    secret_scanning_push_protection {
      status = "enabled"
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "github_repository_vulnerability_alerts" "theme-wizard" {
  repository = github_repository.theme-wizard.name
  enabled    = true
}

resource "github_branch_default" "theme-wizard" {
  branch     = "main"
  repository = github_repository.theme-wizard.name
}

resource "github_repository_ruleset" "theme-wizard-main" {
  enforcement = "active"
  name        = "default-branch-protection"
  repository  = github_repository.theme-wizard.name
  target      = "branch"

  conditions {
    ref_name {
      include = ["~DEFAULT_BRANCH"]
      exclude = []
    }
  }

  rules {
    creation                      = false
    deletion                      = true
    non_fast_forward              = true
    required_linear_history       = true
    required_signatures           = false
    update                        = false
    update_allows_fetch_and_merge = false

    pull_request {
      dismiss_stale_reviews_on_push     = true
      require_code_owner_review         = true
      require_last_push_approval        = false
      required_approving_review_count   = 1
      required_review_thread_resolution = true
    }

    required_status_checks {
      strict_required_status_checks_policy = false

      required_check {
        context = "lint"
      }

      required_check {
        context = "build"
      }
    }
  }
}

# Only allow the `nl-design-system-ci` user to manage Git tags
resource "github_repository_ruleset" "theme-wizard-tag" {
  enforcement = "active"
  name        = "tag-protection"
  repository  = github_repository.theme-wizard.name
  target      = "tag"

  bypass_actors {
    actor_id    = github_team.kernteam-ci.id
    actor_type  = "Team"
    bypass_mode = "always"
  }

  conditions {
    ref_name {
      include = ["~ALL"]
      exclude = []
    }
  }

  rules {
    creation                = true
    deletion                = true
    non_fast_forward        = true
    required_linear_history = true
    required_signatures     = true
    update                  = true
  }
}

resource "github_repository_collaborators" "theme-wizard" {
  repository = github_repository.theme-wizard.name

  team {
    permission = "admin"
    team_id    = github_team.kernteam-admin.id
  }

  team {
    permission = "maintain"
    team_id    = github_team.kernteam-maintainer.id
  }

  team {
    permission = "push"
    team_id    = github_team.kernteam-committer.id
  }

  team {
    permission = "triage"
    team_id    = github_team.kernteam-triage.id
  }

  team {
    permission = "maintain"
    team_id    = github_team.expertteam-digitale-toegankelijkheid-maintainer.id
  }

  team {
    permission = "push"
    team_id    = github_team.expertteam-digitale-toegankelijkheid-committer.id
  }

  team {
    permission = "triage"
    team_id    = github_team.expertteam-digitale-toegankelijkheid-triage.id
  }

  team {
    permission = "push"
    team_id    = github_team.community-contributor.id
  }
}

resource "github_repository_environment" "theme-wizard-publish" {
  environment       = "Publish"
  repository        = github_repository.theme-wizard.name
  can_admins_bypass = false

  deployment_branch_policy {
    protected_branches     = false
    custom_branch_policies = true
  }
}

resource "github_repository_environment" "theme-wizard-maintenance" {
  # Environment for GitHub Actions that need maintenance-scoped secrets
  environment = "Maintenance"
  repository  = github_repository.theme-wizard.name
}

resource "github_repository_environment_deployment_policy" "theme-wizard-publish-main" {
  repository     = github_repository.theme-wizard.name
  environment    = github_repository_environment.theme-wizard-publish.environment
  branch_pattern = github_branch_default.theme-wizard.branch
}

resource "vercel_project" "theme-wizard" {
  name                    = "theme-wizard"
  node_version            = "26.x"
  root_directory          = "packages/theme-wizard-website/"
  enable_preview_feedback = false

  git_repository = {
    type = "github"
    repo = github_repository.theme-wizard.full_name
  }

  vercel_authentication = {
    deployment_type = "none"
  }
}

resource "vercel_project_domain" "theme-wizard" {
  project_id = vercel_project.theme-wizard.id
  domain     = "theme-wizard.nl-design-system-community.nl"
}

resource "vercel_project" "theme-wizard-server" {
  name                                              = "theme-wizard-server"
  node_version                                      = "26.x"
  automatically_expose_system_environment_variables = true
  root_directory                                    = "packages/theme-wizard-server/"
  enable_preview_feedback                           = false

  git_repository = {
    type = "github"
    repo = github_repository.theme-wizard.full_name
  }

  vercel_authentication = {
    deployment_type = "none"
  }
}

resource "vercel_project_domain" "theme-wizard-server" {
  project_id = vercel_project.theme-wizard-server.id
  domain     = "theme-wizard-server.nl-design-system-community.nl"
}

resource "vercel_project" "theme-wizard-viewer" {
  name                                              = "theme-wizard-viewer"
  node_version                                      = "24.x"
  automatically_expose_system_environment_variables = true
  root_directory                                    = "packages/theme-wizard-viewer/"
  enable_preview_feedback                           = false

  git_repository = {
    type = "github"
    repo = github_repository.theme-wizard.full_name
  }

  vercel_authentication = {
    deployment_type = "none"
  }
}

resource "vercel_project_domain" "theme-wizard-viewer" {
  project_id = vercel_project.theme-wizard-viewer.id
  domain     = "theme-wizard-viewer.nl-design-system-community.nl"
}

resource "vercel_project" "clippy-storybook" {
  name                    = "clippy-storybook"
  node_version            = "26.x"
  root_directory          = "packages/clippy-storybook/"
  enable_preview_feedback = false

  git_repository = {
    type = "github"
    repo = github_repository.theme-wizard.full_name
  }

  vercel_authentication = {
    deployment_type = "none"
  }
}
