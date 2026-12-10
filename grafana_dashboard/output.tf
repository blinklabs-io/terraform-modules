output "folder_uid" {
  description = "The UID of the Grafana folder the module's resources are in"
  value       = local.folder_uid
}

output "dashboard_ids" {
  description = "Map of dashboard file names to their IDs"
  value       = { for k, v in grafana_dashboard.this : k => v.id }
}
