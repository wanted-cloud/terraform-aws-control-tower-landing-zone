/*
 * # wanted-cloud/terraform-aws-control-tower-landing-zone
 *
 * Terraform building block managing an AWS Control Tower landing zone. Single
 * resource that provisions the full LZ (audit account, log archive account,
 * baseline SCPs, Identity Center, Config + CloudTrail org-wide). Blueprint-
 * class — applying once builds an entire foundation.
 */

resource "aws_controltower_landing_zone" "this" {
  manifest_json = var.manifest_json
  version       = var.landing_zone_version

  tags = merge(local.metadata.tags, var.tags)

  # NOTE: aws_controltower_landing_zone supports create/update/delete timeouts
  # (no read) per the AWS provider schema (v5.x). The module ships a 120m
  # default in local.definitions.resource_timeouts because real-world LZ
  # provisioning routinely exceeds the broader 30m baseline; consumers can
  # still override per-op via var.metadata.resource_timeouts.
  timeouts {
    create = try(local.metadata.resource_timeouts["aws_controltower_landing_zone"]["create"], local.metadata.resource_timeouts["default"]["create"])
    update = try(local.metadata.resource_timeouts["aws_controltower_landing_zone"]["update"], local.metadata.resource_timeouts["default"]["update"])
    delete = try(local.metadata.resource_timeouts["aws_controltower_landing_zone"]["delete"], local.metadata.resource_timeouts["default"]["delete"])
  }
}
