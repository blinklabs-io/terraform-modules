mock_provider "grafana" {
  mock_resource "grafana_folder" {
    defaults = {
      uid = "created-folder"
    }
  }
}

variables {
  local_directory = "tests/fixtures"
  datasource_uids = {}
}

run "creates_folder_from_title" {
  command = plan

  variables {
    grafana_title = "Created"
  }

  assert {
    condition     = length(grafana_folder.this) == 1 && grafana_folder.this[0].title == "Created"
    error_message = "Without folder_uid the module must create one folder titled grafana_title."
  }
}

run "uses_existing_folder" {
  command = apply

  variables {
    folder_uid = "existing-folder"
  }

  assert {
    condition     = length(grafana_folder.this) == 0
    error_message = "With folder_uid the module must not create a folder."
  }

  assert {
    condition     = alltrue([for group in grafana_rule_group.this : group.folder_uid == "existing-folder"])
    error_message = "With folder_uid the rule groups must go into that folder."
  }

  assert {
    condition     = output.folder_uid == "existing-folder"
    error_message = "folder_uid output must be the folder the rule groups are in."
  }
}

run "requires_title_or_folder" {
  command = plan

  expect_failures = [grafana_folder.this]
}
