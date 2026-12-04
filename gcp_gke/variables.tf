# ── Identity ───────────────────────────────────────────────────────────────────

variable "project_id" {
  description = "GCP project ID to host the cluster in."
  type        = string
}

variable "cluster_name" {
  description = "Name of the GKE cluster. Must start with a lowercase letter and contain only lowercase letters, digits, and hyphens (max 40 chars)."
  type        = string

  validation {
    condition     = can(regex("^[a-z](?:[a-z0-9\\-]{0,38}[a-z0-9])?$", var.cluster_name))
    error_message = "cluster_name must start and end with a lowercase letter or digit, contain only lowercase letters, digits, and hyphens (max 40 chars)."
  }
}

variable "cluster_version" {
  description = "Kubernetes version for the cluster (e.g. '1.33' or 'latest')."
  type        = string
  default     = "latest"
}

variable "region" {
  description = "GCP region to host the cluster in."
  type        = string
  default     = "us-central1"
}

variable "zones" {
  description = "GCP zones for the cluster. All zones must belong to the configured region."
  type        = list(string)
  default     = []
}

# ── Network ────────────────────────────────────────────────────────────────────

variable "vpc_cidr" {
  description = "Primary CIDR block for the subnetwork."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr))
    error_message = "vpc_cidr must be a valid CIDR block (e.g. '10.6.0.0/16')."
  }
}

variable "pod_cidr" {
  description = "Secondary CIDR range for pods."
  type        = string
  default     = "192.168.16.0/20"

  validation {
    condition     = can(cidrnetmask(var.pod_cidr))
    error_message = "pod_cidr must be a valid CIDR block (e.g. '192.168.16.0/20')."
  }
}

variable "services_cidr" {
  description = "Secondary CIDR range for services."
  type        = string
  default     = "192.168.0.0/20"

  validation {
    condition     = can(cidrnetmask(var.services_cidr))
    error_message = "services_cidr must be a valid CIDR block (e.g. '192.168.0.0/20')."
  }
}

variable "vpc_name" {
  description = "Name of the VPC network. Defaults to {cluster_name}-vpc."
  type        = string
  default     = null
}

variable "subnet_name" {
  description = "Name of the subnetwork. Defaults to {cluster_name}-subnet."
  type        = string
  default     = null
}

variable "pod_range_name" {
  description = "Name of the secondary IP range for pods. Defaults to {cluster_name}-pod-range."
  type        = string
  default     = null
}

variable "services_range_name" {
  description = "Name of the secondary IP range for services. Defaults to {cluster_name}-services-range."
  type        = string
  default     = null
}

variable "enable_ula_internal_ipv6" {
  description = "Enable ULA internal IPv6 on the VPC network."
  type        = bool
  default     = false
}

variable "stack_type" {
  description = "IP stack type for the subnetwork (IPV4_ONLY, IPV4_IPV6, or IPV6_ONLY)."
  type        = string
  default     = "IPV4_ONLY"

  validation {
    condition     = contains(["IPV4_ONLY", "IPV4_IPV6", "IPV6_ONLY"], var.stack_type)
    error_message = "stack_type must be IPV4_ONLY, IPV4_IPV6, or IPV6_ONLY."
  }
}

variable "cluster_stack_type" {
  description = "IP stack type for the GKE cluster (IPV4 or IPV4_IPV6)."
  type        = string
  default     = "IPV4"

  validation {
    condition     = contains(["IPV4", "IPV4_IPV6"], var.cluster_stack_type)
    error_message = "cluster_stack_type must be IPV4 or IPV4_IPV6."
  }

  validation {
    condition     = var.cluster_stack_type != "IPV4_IPV6" || contains(["IPV4_IPV6", "IPV6_ONLY"], var.stack_type)
    error_message = "cluster_stack_type IPV4_IPV6 requires stack_type IPV4_IPV6 or IPV6_ONLY."
  }
}

variable "ipv6_access_type" {
  description = "IPv6 access type when stack_type is IPV4_IPV6 (INTERNAL or EXTERNAL). Required when stack_type is IPV4_IPV6."
  type        = string
  default     = null

  validation {
    condition     = var.ipv6_access_type == null || contains(["INTERNAL", "EXTERNAL"], var.ipv6_access_type)
    error_message = "ipv6_access_type must be INTERNAL or EXTERNAL."
  }

  validation {
    condition     = contains(["IPV4_IPV6", "IPV6_ONLY"], var.stack_type) == (var.ipv6_access_type != null)
    error_message = "ipv6_access_type must be set when stack_type is IPV4_IPV6 or IPV6_ONLY, and must be null for IPV4_ONLY."
  }
}

# ── Node pools ─────────────────────────────────────────────────────────────────

variable "node_pools" {
  description = "Map of node pool configurations. Each key is the node pool name. Defaults to empty — the cluster is created with no node pools (remove_default_node_pool = true). Callers must provide at least one pool for workloads to be schedulable."
  type = map(object({
    machine_type            = optional(string, "e2-medium")
    zones                   = optional(list(string), [])
    min_count               = optional(number, 0)
    max_count               = optional(number, 3)
    initial_node_count      = optional(number, 1)
    disk_size_gb            = optional(number, 100)
    disk_type               = optional(string, "pd-balanced")
    image_type              = optional(string, "COS_CONTAINERD")
    auto_repair             = optional(bool, true)
    auto_upgrade            = optional(bool, true)
    strategy                = optional(string, "SURGE")
    max_surge               = optional(number, 1)
    max_unavailable         = optional(number, 0)
    node_pool_soak_duration = optional(string)
    batch_soak_duration     = optional(string)
    batch_node_count        = optional(number)
    batch_percentage        = optional(number)
    preemptible             = optional(bool, false)
    spot                    = optional(bool, false)
    labels                  = optional(map(string), {})
    taints = optional(list(object({
      key    = string
      value  = string
      effect = string
    })), [])
    tags = optional(list(string), [])
  }))
  default = {}

  validation {
    condition = alltrue([
      for pool in values(var.node_pools) : contains(["SURGE", "BLUE_GREEN"], pool.strategy)
    ])
    error_message = "Node pool strategy must be SURGE or BLUE_GREEN."
  }

  validation {
    condition = alltrue([
      for pool in values(var.node_pools) : pool.batch_node_count == null || pool.batch_percentage == null
    ])
    error_message = "Set at most one of batch_node_count and batch_percentage for each node pool."
  }

  validation {
    condition = alltrue([
      for pool in values(var.node_pools) : alltrue([
        for count in [pool.max_surge, pool.max_unavailable, pool.batch_node_count] :
        count == null ? true : count >= 0 && floor(count) == count
      ])
    ])
    error_message = "max_surge, max_unavailable, and batch_node_count must be non-negative integers when set."
  }

  validation {
    condition = alltrue([
      for pool in values(var.node_pools) : pool.batch_percentage == null ? true :
      pool.batch_percentage >= 0 && pool.batch_percentage <= 1
    ])
    error_message = "batch_percentage must be between 0 and 1 inclusive when set."
  }

  validation {
    condition = alltrue([
      for pool in values(var.node_pools) : alltrue([
        for duration in [pool.node_pool_soak_duration, pool.batch_soak_duration] :
        duration == null ? true : can(regex("^[0-9]+(\\.[0-9]{1,9})?s$", duration))
      ])
    ])
    error_message = "Soak durations must be non-negative seconds with an s suffix and at most nine fractional digits."
  }
}

# ── Node service account ───────────────────────────────────────────────────────

variable "node_service_account" {
  description = "Email of an existing service account to use for node pools. If not provided, a new service account named {cluster_name}-node is created and granted roles/logging.logWriter, roles/monitoring.metricWriter, roles/monitoring.viewer, and roles/artifactregistry.reader. When providing a BYO SA, ensure it already has these roles granted in the project."
  type        = string
  default     = null

  validation {
    condition     = var.node_service_account == null || length(trimspace(var.node_service_account)) > 0
    error_message = "node_service_account must be null or a non-empty service account email."
  }
}

# ── Cluster behaviour ──────────────────────────────────────────────────────────

variable "deletion_protection" {
  description = "Prevent accidental cluster deletion via Terraform. Set to false only for ephemeral or test clusters."
  type        = bool
  default     = true
}

variable "release_channel" {
  description = "The release channel for the cluster (UNSPECIFIED, RAPID, REGULAR, STABLE)."
  type        = string
  default     = "UNSPECIFIED"

  validation {
    condition     = contains(["UNSPECIFIED", "RAPID", "REGULAR", "STABLE"], var.release_channel)
    error_message = "release_channel must be one of: UNSPECIFIED, RAPID, REGULAR, STABLE."
  }
}

variable "remove_default_node_pool" {
  description = "Remove the default node pool on cluster creation."
  type        = bool
  default     = true
}

# ── Add-ons ────────────────────────────────────────────────────────────────────

variable "http_load_balancing" {
  description = "Enable the HTTP load balancer add-on."
  type        = bool
  default     = true
}

variable "horizontal_pod_autoscaling" {
  description = "Enable the Horizontal Pod Autoscaler add-on."
  type        = bool
  default     = true
}

variable "enable_vertical_pod_autoscaling" {
  description = "Enable Vertical Pod Autoscaling."
  type        = bool
  default     = false
}

variable "network_policy" {
  description = "Enable the network policy add-on (Calico). Not compatible with Dataplane V2 / Cilium."
  type        = bool
  default     = false
}

variable "dns_cache" {
  description = "Enable NodeLocal DNSCache."
  type        = bool
  default     = false
}

variable "filestore_csi_driver" {
  description = "Enable the Filestore CSI driver."
  type        = bool
  default     = false
}

variable "gce_pd_csi_driver" {
  description = "Enable the GCE Persistent Disk CSI driver."
  type        = bool
  default     = true
}

variable "gcs_fuse_csi_driver" {
  description = "Enable the GCS Fuse CSI driver."
  type        = bool
  default     = false
}

# ── Monitoring ─────────────────────────────────────────────────────────────────

variable "monitoring_enable_managed_prometheus" {
  description = "Enable Google Managed Prometheus."
  type        = bool
  default     = false
}

variable "monitoring_enabled_components" {
  description = "List of monitoring components to enable (e.g. ['SYSTEM_COMPONENTS', 'APISERVER'])."
  type        = list(string)
  default     = []
}

variable "logging_enabled_components" {
  description = "List of logging components to enable (e.g. ['SYSTEM_COMPONENTS', 'WORKLOADS'])."
  type        = list(string)
  default     = []
}

# ── Security ───────────────────────────────────────────────────────────────────

variable "enable_shielded_nodes" {
  description = "Enable Shielded Nodes features."
  type        = bool
  default     = true
}

variable "master_authorized_networks" {
  description = "List of CIDR blocks allowed to reach the Kubernetes master API."
  type = list(object({
    cidr_block   = string
    display_name = string
  }))
  default = []
}

# ── Maintenance ────────────────────────────────────────────────────────────────

variable "maintenance_start_time" {
  description = "Daily maintenance window start time in RFC3339 format (e.g. '05:00')."
  type        = string
  default     = "05:00"
}

variable "maintenance_end_time" {
  description = "Daily maintenance window end time in RFC3339 format. Leave empty for no end time."
  type        = string
  default     = ""
}

variable "maintenance_recurrence" {
  description = "Maintenance recurrence in RFC5545 format. Leave empty for daily."
  type        = string
  default     = ""
}
