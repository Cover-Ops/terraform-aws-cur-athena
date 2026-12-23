variable "project" {
  description = "Short name of the product or company, used in names and the Project tag (lowercase, digits, hyphens)."
  type        = string
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,30}$", var.project))
    error_message = "Use 2-31 characters: lowercase letters, digits and hyphens, starting with a letter."
  }
}

variable "environment" {
  description = "Which environment this is: production, staging or development."
  type        = string
  validation {
    condition     = contains(["production", "staging", "development"], var.environment)
    error_message = "Use production, staging or development."
  }
}

variable "owner" {
  description = "Who answers for spend on what this kit manages: a team or a person's email. Goes in the Owner tag."
  type        = string
  validation {
    condition     = length(trimspace(var.owner)) > 0
    error_message = "Name an owner; an empty Owner tag tells nobody who pays."
  }
}

variable "cost_centre" {
  description = "Cost centre or budget line for the CostCentre tag, e.g. engineering."
  type        = string
  default     = "engineering"
}

variable "bucket_name" {
  description = "Name of the new S3 bucket for the report and Athena results. Leave null for <project>-cur-<account id>."
  type        = string
  default     = null
  validation {
    # S3 bucket naming rules: 3-63 characters, lowercase, no underscores, no dots adjacent to
    # hyphens, and not an IP address. AWS only refuses a bad name part-way through the apply.
    condition = var.bucket_name == null || (
      can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", coalesce(var.bucket_name, "xxx")))
      && !can(regex("(\\.\\.|\\.-|-\\.|^[0-9]+(\\.[0-9]+){3}$)", coalesce(var.bucket_name, "xxx")))
    )
    error_message = "Use a valid S3 bucket name: 3-63 characters, lowercase letters, digits, hyphens and dots, starting and ending with a letter or digit, and not an IP address."
  }
}

variable "force_destroy" {
  description = "Let `terraform destroy` delete the bucket with the reports in it. Leave false outside tests."
  type        = bool
  default     = false
}

variable "results_expire_days" {
  description = "Delete Athena query results after this many days (the reports themselves are kept)."
  type        = number
  default     = 30
  validation {
    # S3 refuses an expiration rule of 0 days, and a fraction silently rounds.
    condition     = var.results_expire_days >= 1 && var.results_expire_days <= 365 && floor(var.results_expire_days) == var.results_expire_days
    error_message = "Use a whole number of days, 1 to 365."
  }
}

variable "extra_tags" {
  description = "More tags to add to everything this kit creates."
  type        = map(string)
  default     = {}
}
