terraform {
  required_version = ">= 1.9"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.100.0"
    }
  }
}

# Minimal single-region landing zone.
#
# REPLACE BEFORE APPLY:
#   - 111111111111: substitute with the AWS account id of the audit account
#     (must already exist in the organization — the LZ resource does NOT
#     create accounts).
#   - 222222222222: substitute with the AWS account id of the log archive
#     account (same constraint as above).
#
# This example pins LZ version 3.3, governs only us-east-1, disables the
# customer-managed KMS key, and seeds a single "Sandbox" OU under the org root.
module "lz" {
  source = "../.."

  landing_zone_version = "3.3"

  manifest_json = jsonencode({
    governedRegions = ["us-east-1"]
    organizationStructure = {
      security = { name = "Security" }
      sandbox  = { name = "Sandbox" }
    }
    centralizedLogging = {
      accountId = "222222222222"
      configurations = {
        loggingBucket      = { retentionDays = 365 }
        accessLoggingBucket = { retentionDays = 3650 }
        kmsKeyArn          = null
      }
      enabled = true
    }
    securityRoles = {
      accountId = "111111111111"
    }
    accessManagement = {
      enabled = true
    }
  })
}
