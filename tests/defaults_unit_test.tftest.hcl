# Plan only, with throwaway credentials and the account lookups answered locally:
# no AWS call, no resources, no cost. Needs Terraform 1.7+ (the module itself runs on 1.6).
provider "aws" {
  region                      = "ap-south-1"
  access_key                  = "mock_access_key"
  secret_key                  = "mock_secret_key"
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
}

override_data {
  target = data.aws_caller_identity.this
  values = {
    account_id = "123456789012"
  }
}

override_data {
  target = data.aws_partition.this
  values = {
    partition = "aws"
  }
}

variables {
  project     = "acme"
  environment = "production"
  owner       = "platform@acme.example"
}

run "defaults_name_the_bucket_after_the_account" {
  command = plan

  assert {
    condition     = aws_s3_bucket.cur.bucket == "acme-cur-123456789012"
    error_message = "With bucket_name null the bucket should be <project>-cur-<account id>."
  }

  # Leaving the reports behind on destroy is the safe default.
  assert {
    condition     = aws_s3_bucket.cur.force_destroy == false
    error_message = "force_destroy must default to false, or terraform destroy would take the reports with it."
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.cur.block_public_policy && aws_s3_bucket_public_access_block.cur.restrict_public_buckets
    error_message = "The bucket holds the whole bill: public access must be blocked."
  }

  assert {
    condition     = aws_s3_bucket_lifecycle_configuration.cur.rule[0].expiration[0].days == 30
    error_message = "Athena results should expire after results_expire_days, 30 by default."
  }

  # A runaway query must not be able to scan the whole report.
  assert {
    condition     = aws_athena_workgroup.cost.configuration[0].bytes_scanned_cutoff_per_query == 1073741824
    error_message = "The workgroup must refuse queries scanning over 1 GB."
  }

  assert {
    condition     = aws_athena_workgroup.cost.configuration[0].enforce_workgroup_configuration
    error_message = "Without enforce_workgroup_configuration a caller can override the scan limit."
  }
}

run "the_table_and_the_export_carry_the_same_columns" {
  command = plan

  # The export's SELECT and the Glue table's columns come from one map; if they ever drift,
  # Athena reads nulls for the missing ones and nobody notices.
  assert {
    condition = alltrue([
      for c in aws_glue_catalog_table.cur.storage_descriptor[0].columns :
      strcontains(aws_bcmdataexports_export.cur.export[0].data_query[0].query_statement, c.name)
    ])
    error_message = "Every column in the Glue table must also be selected by the export."
  }

  assert {
    condition     = aws_glue_catalog_table.cur.parameters["projection.enabled"] == "true"
    error_message = "Partition projection must be on, or Athena needs a crawler to find each month."
  }

  assert {
    condition     = aws_glue_catalog_table.cur.partition_keys[0].name == "billing_period"
    error_message = "The table must be partitioned by billing period."
  }

  assert {
    condition     = length(aws_athena_named_query.q) == 4
    error_message = "The four saved queries should be created."
  }

  assert {
    condition     = alltrue([for q in aws_athena_named_query.q : strcontains(q.query, "acme_production_cost.cur")])
    error_message = "Every saved query must read this kit's own table."
  }
}

run "rejects_a_bucket_name_s3_would_not_accept" {
  command = plan

  variables {
    bucket_name = "Acme_CUR_Bucket"
  }

  expect_failures = [var.bucket_name]
}

run "rejects_an_expiry_of_zero_days" {
  command = plan

  variables {
    results_expire_days = 0
  }

  expect_failures = [var.results_expire_days]
}
