mock_provider "grafana" {}

run "default_is_opt_in" {
  command = plan

  variables {
    data_sources = {
      main = {
        type       = "prometheus"
        name       = "Main"
        url        = "http://main.example:9090"
        is_default = true
      }
      other = {
        type = "prometheus"
        name = "Other"
        url  = "http://other.example:9090"
      }
    }
  }

  assert {
    condition     = grafana_data_source.this["main"].is_default == true
    error_message = "A data source with is_default = true must be the default."
  }

  assert {
    condition     = grafana_data_source.this["other"].is_default == false
    error_message = "A data source without is_default must not be the default."
  }
}

run "rejects_two_defaults" {
  command = plan

  variables {
    data_sources = {
      a = {
        type       = "prometheus"
        name       = "A"
        url        = "http://a.example:9090"
        is_default = true
      }
      b = {
        type       = "prometheus"
        name       = "B"
        url        = "http://b.example:9090"
        is_default = true
      }
    }
  }

  expect_failures = [var.data_sources]
}
