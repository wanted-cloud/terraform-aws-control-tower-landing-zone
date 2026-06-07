variable "manifest_json" {
  description = <<-EOT
    JSON-encoded Control Tower landing zone manifest describing the full LZ
    topology: governed regions, security (audit) and logging (log archive)
    accounts, KMS configuration for organization-wide CloudTrail/Config, and
    the organization-structure block (OUs).

    Construct with `jsonencode({ ... })` from HCL so consumers can read the
    structure at the call site. The manifest schema is documented at:
    https://docs.aws.amazon.com/controltower/latest/userguide/lz-api-launch.html

    Account IDs referenced inside the manifest (`securityRoles.accountId`,
    `centralizedLogging.accountId`, `accessLogging.accountId`) MUST already
    exist in the organization — the LZ resource does NOT create them. Provision
    the audit and log archive accounts via T1.02
    `terraform-aws-organization-account` before applying this module.
  EOT
  type        = string

  validation {
    condition     = can(jsondecode(var.manifest_json))
    error_message = local.metadata.validator_error_messages["aws_controltower_landing_zone_manifest_json"]
  }
}

variable "landing_zone_version" {
  description = <<-EOT
    Control Tower landing zone schema version, formatted as MAJOR.MINOR
    (e.g. `"3.3"`). This pins the LZ baseline version and is **distinct** from
    the Terraform module's own semver — it refers to the AWS Control Tower
    landing zone capability set described at:
    https://docs.aws.amazon.com/controltower/latest/userguide/landing-zone-versions.html

    NOTE: The Terraform variable name is `landing_zone_version` (not `version`)
    because `version` is a reserved input variable name in Terraform — it is
    used as a meta-argument on `module {}` blocks. The variable maps onto the
    underlying resource attribute `version` inside the module.

    Leaving this unpinned (or accepting AWS's current default) means future LZ
    version bumps land out-of-band and surface as drift. Pin explicitly and
    upgrade as a deliberate change — see `latest_available_version` output for
    AWS's current default.
  EOT
  type        = string

  validation {
    condition     = can(regex(local.metadata.validator_expressions["aws_controltower_landing_zone_version"], var.landing_zone_version))
    error_message = local.metadata.validator_error_messages["aws_controltower_landing_zone_version"]
  }
}

variable "tags" {
  description = "Tags applied to the landing zone resource. Merged with module-level wanted-cloud:* tags (lower precedence) — caller tags win on key conflict."
  type        = map(string)
  default     = {}
}
