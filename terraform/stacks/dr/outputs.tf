output "primary_region" {
  value = var.primary_region
}

output "dr_region" {
  value = var.dr_region
}

output "primary_db_identifier" {
  value = module.db_primary.db_instance_identifier
}

output "primary_db_arn" {
  value = module.db_primary.db_instance_arn
}

output "primary_vault_name" {
  value = module.vault_primary.name
}

output "dr_vault_name" {
  value = module.vault_dr.name
}

output "dr_vault_arn" {
  value = module.vault_dr.arn
}

output "backup_role_arn" {
  value = module.backup_plan.role_arn
}

output "dr_db_subnet_group_name" {
  value = module.db_dr.db_subnet_group_name
}

output "dr_db_security_group_id" {
  value = module.db_dr.security_group_id
}

output "primary_bastion_id" {
  value = module.bastion_primary.instance_id
}

output "dr_bastion_id" {
  value = module.bastion_dr.instance_id
}
