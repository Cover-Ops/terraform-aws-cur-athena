# Changelog

Semantic versions. Every release lists its sandbox test result.

## Unreleased
- Tighter bucket policy: AWS billing could write anywhere in the bucket, including over the Athena results. `s3:PutObject` is now limited to `cur/`, where the export writes. The confused-deputy conditions also move from `StringLike` to `StringEquals` on the account id and `ArnLike` on the export ARN, which is what those values are.
- `bucket_name` is validated against S3's naming rules and `results_expire_days` against S3's lifecycle rules. A name with an underscore, or an expiry of 0 days, used to fail part-way through the apply, after the bucket existed.
- `owner` may no longer be blank: an empty Owner tag tells nobody who pays.
- `terraform test` suite (plan only, no credentials, no resources, no cost): the bucket name, the kept-on-destroy default, the public access block, the 1 GB scan cap and its enforcement, that every Glue column appears in the export's `SELECT`, and that the saved queries read this kit's own table.
- `examples/basic` declares its own `required_version` and provider range, so it stands alone as a root module.
- Sandbox test: **not run** (no AWS account touched in this change). The bucket policy changed, so re-run the sandbox apply before releasing: AWS only reports a rejected export destination after the first write attempt.

## 0.1.0 (2026-11-18)
- First release: Your AWS bill as a table: a daily CUR 2.0 export to an encrypted bucket, an Athena table over it with no crawler to pay for, a 1 GB-per-query cap and four saved queries.
- Sandbox test: **passed 2026-11-18** (AWS ap-south-1: apply, re-plan with no changes, destroy, nothing left).
