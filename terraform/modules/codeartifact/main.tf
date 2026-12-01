resource "aws_kms_key" "this" {
  description         = "Encrypts the ${var.domain_name} CodeArtifact domain"
  enable_key_rotation = true
}

resource "aws_kms_alias" "this" {
  name          = "alias/${var.domain_name}-codeartifact"
  target_key_id = aws_kms_key.this.key_id
}

resource "aws_codeartifact_domain" "this" {
  domain         = var.domain_name
  encryption_key = aws_kms_key.this.arn
}

resource "aws_codeartifact_repository" "this" {
  repository  = var.repository_name
  domain      = aws_codeartifact_domain.this.domain
  description = "Proxy for ${var.external_connection}; builds resolve packages only through this repository."

  external_connections {
    external_connection_name = var.external_connection
  }
}
