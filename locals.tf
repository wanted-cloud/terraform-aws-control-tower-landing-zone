locals {
  // Here you can define module metadata
  definitions = {
    tags = {
      ManagedBy             = "Terraform"
      "wanted-cloud:module" = "terraform-aws-control-tower-landing-zone"
      "wanted-cloud:tier"   = "T1.04"
    }
    // Module-level timeout override for the Control Tower landing zone resource.
    // Real-world LZ provisioning routinely exceeds the 30m default — the AWS
    // documentation calls out 60-120 minutes for an initial apply. Consumers
    // can still override per-op via var.metadata.resource_timeouts; the
    // try(...) lookup in main.tf falls back to the broader `default` block.
    resource_timeouts = {
      aws_controltower_landing_zone = {
        create = "120m"
        update = "120m"
        delete = "120m"
      }
    }
    validator_expressions = {
      // AWS Control Tower Landing Zone resource
      // LZ versions are MAJOR.MINOR strings (e.g. "3.3", "3.2"). AWS publishes
      // a discrete catalog of supported versions; the regex enforces shape, not
      // catalog membership — AWS rejects unknown versions at apply time.
      aws_controltower_landing_zone_version = "^[0-9]+\\.[0-9]+$"
      // The manifest_json validator is metadata-only — its condition uses
      // can(jsondecode(var.manifest_json)) directly in variables.tf because
      // structural JSON validity cannot be expressed as a regex. The marker
      // value below keeps the validator_expressions map exhaustive for
      // documentation/discovery purposes.
      aws_controltower_landing_zone_manifest_json = "json"
    }
    validator_error_messages = {
      // AWS Control Tower Landing Zone resource
      aws_controltower_landing_zone_version       = "version must be a MAJOR.MINOR string such as \"3.3\" — see https://docs.aws.amazon.com/controltower/latest/userguide/landing-zone-versions.html for the supported catalog."
      aws_controltower_landing_zone_manifest_json = "manifest_json must be a valid JSON document. Wrap your HCL definition with jsonencode({...}) — see https://docs.aws.amazon.com/controltower/latest/userguide/lz-api-launch.html for the schema."
    }
  }
}
