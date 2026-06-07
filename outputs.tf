output "id" {
  description = "Identifier of the landing zone — equal to the LZ ARN per the AWS provider. Use this value for `terraform import` operations and as the addressing key for downstream automation."
  value       = aws_controltower_landing_zone.this.id
}

output "arn" {
  description = "ARN of the landing zone (format: `arn:aws:controltower:<home-region>:<management-account-id>:landingzone/<LZ_ID>`). Computed by AWS Control Tower at create time."
  value       = aws_controltower_landing_zone.this.arn
}

output "latest_available_version" {
  description = "Latest landing zone version published by AWS Control Tower at refresh time. Compare against `var.landing_zone_version` to detect when an upgrade is available; AWS does NOT upgrade automatically when this value advances."
  value       = aws_controltower_landing_zone.this.latest_available_version
}

output "drift_status" {
  description = "Out-of-band drift signal computed by AWS Control Tower. Each entry exposes a `status` field (`IN_SYNC` or `DRIFTED`). Drift is detected asynchronously by Control Tower itself — Terraform does not trigger drift detection, it only surfaces the most recent status from refresh."
  value       = aws_controltower_landing_zone.this.drift_status
}
