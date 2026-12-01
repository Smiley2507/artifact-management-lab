variable "name" {
  description = "ECR repository name."
  type        = string
}

variable "max_image_count" {
  description = "Number of images to retain."
  type        = number
  default     = 50
}

variable "force_delete" {
  description = "Allow destroying the repository while it still contains images."
  type        = bool
  default     = false
}
