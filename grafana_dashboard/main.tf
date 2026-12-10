resource "grafana_folder" "this" {
  count = var.folder_uid == null ? 1 : 0
  title = var.grafana_title

  lifecycle {
    precondition {
      condition     = var.grafana_title != null
      error_message = "Set grafana_title or folder_uid."
    }
  }
}

moved {
  from = grafana_folder.this
  to   = grafana_folder.this[0]
}

resource "grafana_dashboard" "this" {
  for_each = {
    for filename in fileset("${path.root}/${var.local_directory}", "*.json") :
    filename => length(var.datasource_uids) > 0 ? jsondecode(templatefile("${path.root}/${var.local_directory}/${filename}", {
      datasource_uid_map = var.datasource_uids
    })) : jsondecode(file("${path.root}/${var.local_directory}/${filename}"))
  }

  config_json = jsonencode(each.value)
  folder      = local.folder_uid
}

locals {
  folder_uid = var.folder_uid != null ? var.folder_uid : grafana_folder.this[0].uid
}
