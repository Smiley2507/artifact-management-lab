module "codeartifact" {
  source = "../../modules/codeartifact"

  domain_name         = var.project
  repository_name     = "pypi-store"
  external_connection = "public:pypi"
}

module "ecr" {
  source = "../../modules/ecr"

  name         = "${var.project}-api"
  force_delete = var.ecr_force_delete
}

module "github_oidc" {
  source = "../../modules/github-oidc"

  role_name                   = "${var.project}-github-actions"
  github_repository           = var.github_repository
  create_oidc_provider        = var.create_oidc_provider
  ecr_repository_arn          = module.ecr.repository_arn
  codeartifact_domain_arn     = module.codeartifact.domain_arn
  codeartifact_repository_arn = module.codeartifact.repository_arn
}
