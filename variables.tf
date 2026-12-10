variable "data_sources" {
  type = map(object({
    type       = string
    name       = string
    url        = string
    pdc        = optional(string)
    is_default = optional(bool, false)
  }))
  description = "Map of data sources with type, name, URL, optional PDC (Private Data Source Connect) network ID, and optional is_default, which makes that data source the organization default."

  validation {
    condition     = length(var.data_sources) == length(distinct([for ds in var.data_sources : ds.name]))
    error_message = "Each data source must have a unique name."
  }

  validation {
    condition     = length([for ds in var.data_sources : ds if ds.is_default]) <= 1
    error_message = "At most one data source can be the default."
  }
}
