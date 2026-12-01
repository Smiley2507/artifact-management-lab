output "github_variables" {
  description = "Values to set as GitHub Actions repository variables."
  value = {
    AWS_REGION              = var.region
    AWS_ROLE_ARN            = module.github_oidc.role_arn
    ECR_REPOSITORY          = module.ecr.repository_name
    CODEARTIFACT_DOMAIN     = module.codeartifact.domain_name
    CODEARTIFACT_OWNER      = module.codeartifact.domain_owner
    CODEARTIFACT_REPOSITORY = module.codeartifact.repository_name
  }
}

output "ecr_repository_url" {
  value = module.ecr.repository_url
}
