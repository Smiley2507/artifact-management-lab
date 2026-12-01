output "domain_name" {
  value = aws_codeartifact_domain.this.domain
}

output "domain_owner" {
  value = aws_codeartifact_domain.this.owner
}

output "domain_arn" {
  value = aws_codeartifact_domain.this.arn
}

output "repository_name" {
  value = aws_codeartifact_repository.this.repository
}

output "repository_arn" {
  value = aws_codeartifact_repository.this.arn
}
