<!-- BEGIN_TF_DOCS -->
# wanted-cloud/terraform-aws-control-tower-landing-zone

Terraform building block managing an AWS Control Tower landing zone. Single
resource that provisions the full LZ (audit account, log archive account,
baseline SCPs, Identity Center, Config + CloudTrail org-wide). Blueprint-
class — applying once builds an entire foundation.

## Table of contents

- [Requirements](#requirements)
- [Providers](#providers)
- [Variables](#inputs)
- [Outputs](#outputs)
- [Resources](#resources)
- [Usage](#usage)
- [Importing existing resources](#importing-existing-resources)
- [Gotchas](#gotchas)
- [Contributing](#contributing)

## Requirements

The following requirements are needed by this module:

- <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) (>= 1.9)

- <a name="requirement_aws"></a> [aws](#requirement\_aws) (5.100.0)

## Providers

The following providers are used by this module:

- <a name="provider_aws"></a> [aws](#provider\_aws) (5.100.0)

## Required Inputs

The following input variables are required:

### <a name="input_landing_zone_version"></a> [landing\_zone\_version](#input\_landing\_zone\_version)

Description: Control Tower landing zone schema version, formatted as MAJOR.MINOR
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

Type: `string`

### <a name="input_manifest_json"></a> [manifest\_json](#input\_manifest\_json)

Description: JSON-encoded Control Tower landing zone manifest describing the full LZ  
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

Type: `string`

## Optional Inputs

The following input variables are optional (have default values):

### <a name="input_metadata"></a> [metadata](#input\_metadata)

Description: Metadata definitions for the module, this is optional construct allowing override of the module defaults defintions of validation expressions, error messages, resource timeouts and default tags.

Type:

```hcl
object({
    resource_timeouts = optional(
      map(
        object({
          create = optional(string, "30m")
          read   = optional(string, "5m")
          update = optional(string, "30m")
          delete = optional(string, "30m")
        })
      ), {}
    )
    tags                     = optional(map(string), {})
    validator_error_messages = optional(map(string), {})
    validator_expressions    = optional(map(string), {})
  })
```

Default: `{}`

### <a name="input_tags"></a> [tags](#input\_tags)

Description: Tags applied to the landing zone resource. Merged with module-level wanted-cloud:* tags (lower precedence) — caller tags win on key conflict.

Type: `map(string)`

Default: `{}`

## Outputs

The following outputs are exported:

### <a name="output_arn"></a> [arn](#output\_arn)

Description: ARN of the landing zone (format: `arn:aws:controltower:<home-region>:<management-account-id>:landingzone/<LZ_ID>`). Computed by AWS Control Tower at create time.

### <a name="output_drift_status"></a> [drift\_status](#output\_drift\_status)

Description: Out-of-band drift signal computed by AWS Control Tower. Each entry exposes a `status` field (`IN_SYNC` or `DRIFTED`). Drift is detected asynchronously by Control Tower itself — Terraform does not trigger drift detection, it only surfaces the most recent status from refresh.

### <a name="output_id"></a> [id](#output\_id)

Description: Identifier of the landing zone — equal to the LZ ARN per the AWS provider. Use this value for `terraform import` operations and as the addressing key for downstream automation.

### <a name="output_latest_available_version"></a> [latest\_available\_version](#output\_latest\_available\_version)

Description: Latest landing zone version published by AWS Control Tower at refresh time. Compare against `var.landing_zone_version` to detect when an upgrade is available; AWS does NOT upgrade automatically when this value advances.

## Resources

The following resources are used by this module:

- [aws_controltower_landing_zone.this](https://registry.terraform.io/providers/hashicorp/aws/5.100.0/docs/resources/controltower_landing_zone) (resource)

## Usage

> For more detailed examples navigate to `examples` folder of this repository.

This module is a Tier-1 (T1.04) Foundation **Blueprint** in the wanted-cloud
AWS catalog and represents the **Control Tower path** to a landing zone.
Applying it stands up an entire LZ in one shot: audit account enrollment,
log archive account enrollment, baseline SCPs, IAM Identity Center, and
organization-wide AWS Config + CloudTrail. It is the right fit for
**greenfield AWS estates with fewer than 10 accounts, low regulatory
burden, where a fixed home region is acceptable and Account Factory
self-service vending is desired**.

The sibling DIY path is T8.02 `terraform-aws-platform-landing-zone`, which
composes the same controls and accounts from primitives with full control
over every wire. Pick **one** path per engagement — they are not mutually
exclusive at the framework level, but mixing them in a single AWS
Organization invites drift and import pain. The Control Tower path
optimises for speed-of-setup and Account Factory; the DIY path optimises
for flexibility, regulatory bespoke-ness, and multi-region home regions.

Module was also published via Terraform Registry and can be used as a module from the registry.

```hcl
module "lz" {
  source  = "wanted-cloud/control-tower-landing-zone/aws"
  version = "~> 0.1"

  landing_zone_version = "3.3"
  manifest_json        = jsonencode({ /* see examples */ })
}
```

This module is intentionally a **single-resource building block** — one LZ
per module instance. AWS allows only one Control Tower landing zone per
Organization, so the N-to-1 root-level fanout pattern used elsewhere in
the catalog does NOT apply here: one Organization, one module instance,
one apply.

### Minimal — single-region LZ with default KMS

```hcl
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
```

### Multi-region — customer KMS, additional OUs

```hcl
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
```

## Importing existing resources

When a landing zone already exists (it was set up via the AWS console or by
a prior automation run), import it before the first `terraform apply`. The
import id is the LZ ARN:

```bash
terraform import 'module.lz.aws_controltower_landing_zone.this' \
  'arn:aws:controltower:us-east-1:111111111111:landingzone/XYZ123ABC456DEF'
```

Locate the LZ id via the Control Tower console under **Settings → Landing
zone settings**, or programmatically with:

```bash
aws controltower list-landing-zones --region <home-region>
```

After import, run `terraform plan` and reconcile any drift on
`manifest_json` and `landing_zone_version` before the next apply. Drift on
`governedRegions` or `centralizedLogging.accountId` is structurally
destructive — review the plan output character-by-character before
approving.

## Gotchas

Read these before applying in any organization that matters.

| # | Gotcha | Mitigation |
|---|---|---|
| 1 | **Initial apply takes 60-120 minutes.** Control Tower provisions audit + log archive enrollments, baseline SCPs, Identity Center, and org-wide Config + CloudTrail synchronously inside the single resource call. Default Terraform timeouts are too short. | Module ships 120m `create`/`update`/`delete` defaults via `local.definitions.resource_timeouts["aws_controltower_landing_zone"]`. Override per-op via `var.metadata.resource_timeouts` if your org needs longer. |
| 2 | **One LZ per AWS Organization.** Applying this resource twice in the same Organization fails — AWS rejects the second `CreateLandingZone` call. | If a console-created LZ already exists, `terraform import` before the first apply (see "Importing existing resources"). Never declare two instances of this module against the same Organization. |
| 3 | **Home region is pinned by the management account.** The LZ inherits the management account's home region; changing it requires a full LZ teardown and re-launch from the new home region. This is NOT a Terraform-managed operation. | Decide the home region before T1.01 (the Organization module). Treat the home region as immutable for the lifetime of the LZ. |
| 4 | **Manifest changes can force account moves.** Edits to `governedRegions`, `centralizedLogging.accountId`, or `organizationStructure` may cause Control Tower to re-enroll accounts or move them between OUs. The Terraform plan shows a `~ manifest_json` diff but NOT the per-account blast radius. | Diff the rendered `manifest_json` against the previous applied version manually before approving. Stage manifest changes through a non-production Organization first when possible. |
| 5 | **Account IDs in the manifest must already exist.** The LZ resource does NOT create the audit (`securityRoles.accountId`) or log archive (`centralizedLogging.accountId`) accounts. Referencing a non-existent account id fails at apply with an opaque AWS error. | Provision the audit + log archive accounts via T1.02 `terraform-aws-organization-account` first, then pass their ids into the manifest. After the LZ is up, additional member accounts should be vended via Account Factory rather than `terraform-aws-organization-account` to keep Control Tower enrollment consistent. |
| 6 | **Destroy is destructive at the Organization level.** `terraform destroy` decommissions the LZ baseline (SCPs, Config aggregator, CloudTrail trail) but does NOT delete the audit or log archive accounts, the S3 log bucket data, or the KMS key. Manual cleanup is required to fully tear down. | Treat destroy as a rare, planned operation. Document the post-destroy cleanup checklist (close accounts, empty S3 buckets, schedule KMS key deletion) at the consumer level. |
| 7 | **Identity Center is mandatory in LZ v3+.** Setting `accessManagement.enabled = false` in the manifest may be silently rejected or cause unexpected re-enablement on the next AWS-side reconciliation. The provider does NOT validate this. | Leave Identity Center enabled for v3.x manifests. If your org genuinely cannot run Identity Center, the Control Tower path is the wrong fit — use the T8.02 DIY path instead. |
| 8 | **`landing_zone_version` pinning matters.** Leaving the LZ at AWS's current default means version bumps land out-of-band and surface as drift on the next refresh. The module exposes the AWS-side latest as `output "latest_available_version"` for visibility. | Always pin `landing_zone_version` explicitly. Upgrade as a deliberate change with a tested manifest, never by accepting whatever AWS publishes that day. |
| 9 | **Drift detection runs out-of-band.** Control Tower itself detects drift on a Control-Tower-internal schedule; Terraform does NOT trigger drift detection. The `drift_status` output surfaces the most recent status at refresh time only. | Watch `output "drift_status"` after each `terraform refresh` / `plan`. Investigate `DRIFTED` immediately — drift usually means a console-driven change to an SCP, the audit account, or the log archive bucket. |
| 10 | **The Terraform variable is `landing_zone_version`, not `version`.** `version` is a reserved input variable name in Terraform (it is the meta-argument used on `module {}` blocks for registry source pinning), so this module exposes the LZ schema version as `var.landing_zone_version`. The resource attribute is still `version` internally. | Use `landing_zone_version = "3.3"` at the call site. |
| 11 | **Blueprint vs DIY — pick one path per engagement.** This module is the Control Tower (Blueprint) path; T8.02 `terraform-aws-platform-landing-zone` is the DIY composition. They are sibling paths optimised for different client profiles. Mixing them in the same Organization causes import collisions and drift. | Make the path choice at engagement-scoping time, document the decision in the consumer's repo, and never partially-migrate. |

## Contributing

_Contributions are welcomed and must follow [Code of Conduct](https://github.com/wanted-cloud/.github?tab=coc-ov-file) and common [Contributions guidelines](https://github.com/wanted-cloud/.github/blob/main/docs/CONTRIBUTING.md)._

> If you'd like to report security issue please follow [security guidelines](https://github.com/wanted-cloud/.github?tab=security-ov-file).
---
<sup><sub>_2025 &copy; All rights reserved - WANTED.solutions s.r.o._</sub></sup>
<!-- END_TF_DOCS -->
