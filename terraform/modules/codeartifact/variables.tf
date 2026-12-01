variable "domain_name" {
  description = "CodeArtifact domain name."
  type        = string
}

variable "repository_name" {
  description = "Repository that proxies the public upstream."
  type        = string
}

variable "external_connection" {
  description = "Public upstream to proxy."
  type        = string

  validation {
    condition     = contains(["public:pypi", "public:npmjs"], var.external_connection)
    error_message = "external_connection must be public:pypi or public:npmjs."
  }
}
