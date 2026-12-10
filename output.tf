output "folder_uid" {
  description = "The UID of the Grafana folder the module's resources are in"
  value       = local.folder_uid
}

output "rule_group_ids" {
  description = "Map of rule group keys to their IDs"
  value       = { for k, v in grafana_rule_group.this : k => v.id }
}
