mock_provider "google" {}

mock_provider "kubernetes" {}
mock_provider "random" {}

variables {
  project_id           = "example-project"
  cluster_name         = "upgrade-policy-test"
  cluster_version      = "1.33.4-gke.1234567"
  region               = "us-central1"
  zones                = ["us-central1-a"]
  vpc_cidr             = "10.10.0.0/16"
  node_service_account = "nodes@example-project.iam.gserviceaccount.com"
}

run "upgrade_policies" {
  command = plan

  plan_options {
    target = [module.gke.google_container_node_pool.pools]
  }

  variables {
    node_pools = {
      default = { zones = ["us-central1-a"] }
      surge = {
        zones           = ["us-central1-a"]
        strategy        = "SURGE"
        max_surge       = 3
        max_unavailable = 2
      }
      blue = {
        zones                   = ["us-central1-a"]
        strategy                = "BLUE_GREEN"
        node_pool_soak_duration = "3600s"
        batch_soak_duration     = "0s"
        batch_node_count        = 1
      }
      percentage = {
        zones                   = ["us-central1-a"]
        strategy                = "BLUE_GREEN"
        node_pool_soak_duration = "600s"
        batch_soak_duration     = "30s"
        batch_percentage        = 0.5
      }
    }
  }
}

run "invalid_strategy" {
  command = plan

  variables {
    node_pools = {
      invalid = { strategy = "UNKNOWN" }
    }
  }

  expect_failures = [var.node_pools]
}

run "conflicting_batch_sizes" {
  command = plan

  variables {
    node_pools = {
      invalid = {
        strategy         = "BLUE_GREEN"
        batch_node_count = 1
        batch_percentage = 0.5
      }
    }
  }

  expect_failures = [var.node_pools]
}
