output "plan_id" {
  value = aws_backup_plan.this.id
}

output "role_arn" {
  value = aws_iam_role.this.arn
}
