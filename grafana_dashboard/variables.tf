variable "local_directory" {
  type        = string
  description = "Local directory containing dashboard JSON files (relative to Terraform root)."
}

variable "grafana_title" {
  type        = string
  description = "Title of the Grafana folder the module creates. Required unless folder_uid is set."
  default     = null
}

variable "folder_uid" {
  type        = string
  description = "UID of an existing Grafana folder to use instead of creating one. It must be known at plan time, since it decides whether the module creates a folder."
  default     = null
}

variable "datasource_uids" {
  type        = map(string)
  description = "Map of data source names to their respective UIDs for template substitution."
  default     = {}
}
