terraform {
  required_version = ">= 1.9"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.100.0"
    }
  }
}

# Multi-region landing zone with a customer-managed KMS key, additional OUs,
# and Identity Center enabled.
#
# REPLACE BEFORE APPLY:
#   - 111111111111: substitute with the AWS account id of the audit account
#     (must already exist — provision via T1.02 terraform-aws-organization-
#     account before applying this module).
#   - 222222222222: substitute with the AWS account id of the log archive
#     account (same constraint).
#   - arn:aws:kms:us-east-1:111111111111:key/REPLACE-WITH-REAL-KEY-ARN:
#     substitute with the ARN of a customer-managed KMS key already provisioned
#     in the management account; the key policy MUST grant Control Tower access
#     per https://docs.aws.amazon.com/controltower/latest/userguide/configure-kms-keys.html
#
# Pins LZ version 3.3, governs us-east-1 + us-west-2, seeds Security/Workloads
# OUs, and enables Identity Center (IAM Identity Center / AWS SSO).
module "lz" {
  source = "../.."

  landing_zone_version = "3.3"

  manifest_json = jsonencode({
    governedRegions = ["us-east-1", "us-west-2"]
    organizationStructure = {
      security  = { name = "Security" }
      workloads = { name = "Workloads" }
    }
    centralizedLogging = {
      accountId = "222222222222"
      configurations = {
        loggingBucket       = { retentionDays = 2555 }
        accessLoggingBucket = { retentionDays = 3650 }
        kmsKeyArn           = "arn:aws:kms:us-east-1:111111111111:key/REPLACE-WITH-REAL-KEY-ARN"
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

  tags = {
    Environment = "production"
    Owner       = "platform-team"
    CostCenter  = "foundation"
  }
}
