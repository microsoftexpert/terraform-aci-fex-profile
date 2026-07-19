# 💙 Cisco ACI **FEX Profile** Terraform Module

> Manage a Cisco ACI **FEX Profile** — the fabric access-policy grouping object (class `infraFexP`, DN `uni/infra/fexprof-{name}`) for fabric-extender bundle groups — as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-composite-8957E5)
![Resources](https://img.shields.io/badge/resources-2-2E7D32)

## 🧩 Overview

This module manages an ACI FEX Profile together with its bundle groups as one coherent, secure-by-default
unit:

- 🧩 **The FEX Profile** (`aci_fex_profile.this`) — the fabric access-policy object, addressed by the Distinguished Name `uni/infra/fexprof-{name}`, that groups the fabric-extender bundle-group associations used by access (interface) policy.
- 🔌 **Bundle groups** (`aci_fex_bundle_group.this`) — the association points that bind a fabric-facing aggregate interface (and optionally a monitoring policy) to this profile, created with `for_each` over a typed, keyed map.
- 🏷️ **The ACI metadata tail** — `annotation` (preserved as `orchestrator:terraform`), `name_alias`, and `description`, plus `owner_key` / `owner_tag` and the `annotations` / `tags` key-value lists on the keystone.
- 🔑 **Scope, not credentials** — the FEX Profile is a fabric access-policy object with no parent DN; authentication and the APIC URL are the caller's provider concern and are never module variables.

> 💡 **Why it matters:** fabric extenders (FEX) let a leaf switch's port count scale out to more host-facing interfaces, and the FEX Profile is the access-policy anchor those interfaces attach through. A consistent, identifiable, least-privilege FEX Profile — with its bundle groups declared and versioned alongside it — is what lets an access-policy switch profile bind a FEX deterministically.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  apic["Cisco APIC fabric (provider auth, out of band)"]:::ext
  fexp["terraform-aci-fex-profile (this module)"]:::this
  infra["aci_fex_profile - class infraFexP - DN uni/infra/fexprof-{name}"]:::keystone
  aggr["access bundle / interface-profile modules (pcAggrIf)"]:::sib
  mon["terraform-aci-monitoring-policy"]:::sib
  aps["access port selector modules"]:::sib

  apic -->|"provider configured by caller"| fexp
  fexp -->|"manages"| infra
  aggr -->|"aggregate-interface DN via relation_infra_rs_fex_bndl_grp_to_aggr_if"| fexp
  mon -->|"monitoring-policy DN via relation_infra_rs_mon_fex_infra_pol"| fexp
  fexp -->|"id (fex_profile_dn)"| aps

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

The FEX Profile sits between the fabric-facing aggregate-interface / monitoring-policy objects its bundle
groups reference, and the access-policy selectors (e.g. an access port selector) that bind a switch/port
block to this profile. It takes no parent DN — it composes directly under `uni/infra` — and emits an `id`
(its DN) that downstream access-policy objects consume as `fex_profile_dn`.

## 🧬 What this module builds

```mermaid
graph TD
  n["fex_profile.name (required, immutable)"]:::in
  meta["annotation / name_alias / description / owner_key / owner_tag"]:::in
  at["annotations / tags (key/value maps)"]:::in
  this["aci_fex_profile.this (keystone, infraFexP)"]:::this
  bg_in["fex_bundle_groups (keyed map)"]:::in
  bg["aci_fex_bundle_group.this (for_each, infraFexBndlGrp)"]:::child
  oid["output: id (DN uni/infra/fexprof-{name})"]:::out
  onm["output: name"]:::out
  obg["output: fex_bundle_group_dns"]:::out

  n --> this
  meta --> this
  at --> this
  this --> oid
  this --> onm
  bg_in --> bg
  this --> bg
  bg --> obg

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef child fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_fex_profile` | `this` | 1 (keystone) | The FEX Profile (`infraFexP`). |
| `aci_fex_bundle_group` | `this` | 0-N (`for_each`) | Bundle groups under the profile (`infraFexBndlGrp`), with their aggregate-interface and monitoring-policy relations. |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | None — the FEX Profile is a fabric access-policy object under `uni/infra` (no parent DN). |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`fex_profile.name` is immutable.** Changing it forces replacement — a brand-new profile, and every bundle group and access-policy binding under it goes with it.
- ℹ️ **`aci_fex_profile` is a migrated (plugin-framework) resource** in this provider line. `annotations` / `tags` are typed `{ key, value }` lists — assigned with `=`, not as HCL `block {}` stanzas.
- ⚠️ **`aci_fex_bundle_group` is a classic (SDKv2) resource**, not migrated — its provider doc predates the tfplugindocs `## API Information` format and never names an explicit ACI class. This module documents it as `infraFexBndlGrp`, inferred from the ACI object model's infra bundle-group naming convention (the same convention that names `infraAccBndlGrp` for access bundle groups); the live schema is the source of truth for its arguments, all of which this module implements as given.
- ⚠️ **`aci_fex_bundle_group` takes `fex_profile_dn`, not `parent_dn`.** This is a classic resource with its own dedicated parent attribute — there is no generic `parent_dn` on it and no deprecated alternative; `fex_profile_dn` is the current, correct way to wire the parent.
- ℹ️ **Bundle-group relations are flat, not typed.** `relation_infra_rs_fex_bndl_grp_to_aggr_if` (a **set** of DN strings to class `pcAggrIf`) and `relation_infra_rs_mon_fex_infra_pol` (a **single** DN string to class `monInfraPol`) are classic flat `relation_*` attributes — there is no typed `relation_to_*` shape on this resource.
- ℹ️ **`annotation` (singular) and `annotations` (plural) are different fields** on the keystone. `annotation` is the single orchestrator marker (defaults to `orchestrator:terraform`); `annotations` is the separate user-defined tagAnnotation list.
- ℹ️ **`id` is the DN** (`uni/infra/fexprof-{name}`), computed by APIC at create. It is the value downstream access-policy objects consume as `fex_profile_dn`.
- ⚠️ **`validate_relation_dn` (provider default `true`)** means a bundle group's aggregate-interface or monitoring-policy relation pointing at a DN that does not yet exist will fail at apply — create the target first, or wire it by reference.

## 🔑 Required APIC Roles & Privileges

Scope the caller's APIC login to the least privilege this module needs:

- **Create / delete a FEX Profile and its bundle groups:** the `access-admin` role (or a custom role with fabric access-policy **write** privilege), typically scoped to the `all` security domain — access policy is a fabric-wide construct, not tenant-scoped.
- **Referenced aggregate interfaces / monitoring policy:** **read** on every `pcAggrIf` targeted by `relation_infra_rs_fex_bndl_grp_to_aggr_if` and on any `monInfraPol` targeted by `relation_infra_rs_mon_fex_infra_pol`.

The module never sees a credential — authentication is a provider/caller concern supplied out of band (e.g. `ACI_USERNAME` / `ACI_PASSWORD`, or `ACI_PRIVATE_KEY` / `ACI_CERT_NAME` for signature-based auth).

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the provider configured and authenticated by the caller.
- In production, the provider should be configured with `insecure = false` and proper CA trust — the provider's own default (`insecure = true`, skip TLS verification) is not a safe steady state.
- Any aggregate interface referenced by `relation_infra_rs_fex_bndl_grp_to_aggr_if` and any monitoring policy referenced by `relation_infra_rs_mon_fex_infra_pol` must exist (or be created in the same configuration) so the provider's DN validation passes.
- No parent object is required — the FEX Profile is created directly under `uni/infra`.

## 📁 Module Structure

```
terraform-aci-fex-profile/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # the fex_profile object + the fex_bundle_groups map — typed, secure defaults
├── main.tf          # aci_fex_profile.this (keystone) + aci_fex_bundle_group.this (for_each)
├── outputs.tf       # id (the DN) first, then name and fex_bundle_group_dns
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "fex_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fex-profile.git?ref=v1.0.0"

  fex_profile = {
    name        = "fexprof-rack12"
    description = "FEX profile for rack 12 host-facing extenders"
  }
}

output "fex_profile_dn" {
  value = module.fex_profile.id # pass this as fex_profile_dn to access-policy selector modules
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `fex_profile` | `object({...})` | caller (name + metadata tail) |
| `fex_bundle_groups` | `map(object({...}))` | caller (name + metadata + aggregate-interface / monitoring-policy relations by DN, keyed by bundle-group name) |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | FEX Profile DN (`uni/infra/fexprof-{name}`) — primary reference | access port selectors and other access-policy objects (as `fex_profile_dn`) |
| `name` | FEX Profile name | composition / audit |
| `fex_bundle_group_dns` | Map of bundle-group key → bundle-group DN | audits / downstream reference |

## 📚 Example Library

<details><summary><strong>1 · Minimal — a FEX Profile with secure defaults</strong></summary>

```hcl
module "fex_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fex-profile.git?ref=v1.0.0"

  fex_profile = {
    name = "fexprof-rack12"
  }
}
```

> 💡 The minimal call creates only the FEX Profile. `annotation` is preserved as `orchestrator:terraform`, and no bundle group is created — nothing permissive by default.
</details>

<details><summary><strong>2 · Description and GUI alias</strong></summary>

```hcl
module "fex_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fex-profile.git?ref=v1.0.0"

  fex_profile = {
    name        = "fexprof-rack12"
    name_alias  = "Rack 12 FEX Profile"
    description = "Groups the bundle associations for rack 12 fabric extenders"
  }
}
```

> ℹ️ `name_alias` is a display alias shown in the APIC GUI; `name` remains the immutable identity encoded in the DN.
</details>

<details><summary><strong>3 · A custom annotation marker</strong></summary>

```hcl
module "fex_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fex-profile.git?ref=v1.0.0"

  fex_profile = {
    name       = "fexprof-rack12"
    annotation = "orchestrator:terraform:platform-team"
  }
}
```

> 🔒 Keep the `orchestrator:terraform` prefix so Terraform-managed objects stay identifiable in APIC. This suite defaults `annotation` to `orchestrator:terraform`; override it only to extend, not to erase, that marker.
</details>

<details><summary><strong>4 · User metadata via the annotations (tagAnnotation) list</strong></summary>

```hcl
module "fex_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fex-profile.git?ref=v1.0.0"

  fex_profile = {
    name = "fexprof-rack12"
    annotations = {
      "cost-center" = "CC-4021"
      "environment" = "production"
      "owner"       = "network-platform"
    }
  }
}
```

> ℹ️ `annotations` is given as an ergonomic `{ key = value }` map and rendered as the ACI `tagAnnotation` `{key, value}` list. Keys are unique by construction.
</details>

<details><summary><strong>5 · Classification tags (tagTag) list</strong></summary>

```hcl
module "fex_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fex-profile.git?ref=v1.0.0"

  fex_profile = {
    name = "fexprof-rack12"
    tags = {
      "tier" = "gold"
      "pci"  = "in-scope"
    }
  }
}
```

> ℹ️ `tags` maps to the ACI `tagTag` list — use it for classification/labeling distinct from the free-form `annotations`.
</details>

<details><summary><strong>6 · Ownership and correlation keys</strong></summary>

```hcl
module "fex_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fex-profile.git?ref=v1.0.0"

  fex_profile = {
    name      = "fexprof-rack12"
    owner_key = "cmdb-7712"
    owner_tag = "provisioned-by-network-automation"
  }
}
```

> ℹ️ `owner_key` and `owner_tag` let external systems correlate this object with their own records — neither carries security posture.
</details>

<details><summary><strong>7 · A single bundle group, no relations</strong></summary>

```hcl
module "fex_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fex-profile.git?ref=v1.0.0"

  fex_profile = {
    name = "fexprof-rack12"
  }

  fex_bundle_groups = {
    "rack12-bundle" = {
      name        = "rack12-bundle"
      description = "Bundle group for the rack 12 FEX uplinks"
    }
  }
}
```

> 💡 A bundle group with no relations is valid — bind it to an aggregate interface once the fabric-facing port-channel policy exists.
</details>

<details><summary><strong>8 · A bundle group with an aggregate-interface relation</strong></summary>

```hcl
module "fex_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fex-profile.git?ref=v1.0.0"

  fex_profile = {
    name = "fexprof-rack12"
  }

  fex_bundle_groups = {
    "rack12-bundle" = {
      name = "rack12-bundle"
      relation_infra_rs_fex_bndl_grp_to_aggr_if = [
        "uni/infra/funcprof/accbundle-rack12-po/aggrif-[eth1/1-2]"
      ]
    }
  }
}
```

> ⚠️ The referenced aggregate interface must exist (or be created in the same apply). With the provider's `validate_relation_dn` default of `true`, a dangling relation fails at apply — fix the missing interface rather than disabling validation.
</details>

<details><summary><strong>9 · A bundle group with a monitoring-policy relation</strong></summary>

```hcl
module "fex_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fex-profile.git?ref=v1.0.0"

  fex_profile = {
    name = "fexprof-rack12"
  }

  fex_bundle_groups = {
    "rack12-bundle" = {
      name = "rack12-bundle"
      relation_infra_rs_mon_fex_infra_pol = "uni/fabric/monfab-default"
    }
  }
}
```

> ℹ️ `relation_infra_rs_mon_fex_infra_pol` is a single DN, not a list — one monitoring policy per bundle group.
</details>

<details><summary><strong>10 · Multiple bundle groups from one profile</strong></summary>

```hcl
module "fex_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fex-profile.git?ref=v1.0.0"

  fex_profile = {
    name = "fexprof-rack12"
  }

  fex_bundle_groups = {
    "rack12-bundle-a" = { name = "rack12-bundle-a" }
    "rack12-bundle-b" = { name = "rack12-bundle-b" }
  }
}
```

> 💡 `fex_bundle_groups` is a map keyed by a stable natural key (the bundle group's own `name`) — adding or removing an entry never churns the others.
</details>

<details><summary><strong>11 · A fully-annotated FEX Profile (all metadata + a bundle group)</strong></summary>

```hcl
module "fex_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fex-profile.git?ref=v1.0.0"

  fex_profile = {
    name        = "fexprof-rack12"
    name_alias  = "Rack 12 FEX Profile"
    description = "Groups the bundle associations for rack 12 fabric extenders"
    owner_key   = "cmdb-7712"
    owner_tag   = "network-automation"
    annotations = { "cost-center" = "CC-4021", "environment" = "production" }
    tags        = { "tier" = "gold" }
  }

  fex_bundle_groups = {
    "rack12-bundle" = {
      name        = "rack12-bundle"
      description = "Primary uplink bundle for rack 12"
      relation_infra_rs_fex_bndl_grp_to_aggr_if = [
        "uni/infra/funcprof/accbundle-rack12-po/aggrif-[eth1/1-2]"
      ]
      relation_infra_rs_mon_fex_infra_pol = "uni/fabric/monfab-default"
    }
  }
}
```

</details>

<details><summary><strong>12 · Least-privilege operating model (documentation variant)</strong></summary>

```hcl
# Configure the provider with a login scoped to access-policy management only —
# not a fabric-wide admin — for day-2 changes to an existing FEX Profile.
provider "aci" {
  # username    = "svc-access-admin"    # an access-admin role
  # private_key = var.apic_private_key  # signature auth avoids login-rate limits
  # cert_name   = "terraform-cert"
  # url         = "https://apic.example.com"
  # insecure    = false
}

module "fex_profile" {
  source      = "git::https://github.com/microsoftexpert/terraform-aci-fex-profile.git?ref=v1.0.0"
  fex_profile = { name = "fexprof-rack12" }
}
```

> 🔒 Access policies are fabric-scoped; scope automation logins to the `access-admin` role rather than a fabric-wide `admin` account. Prefer signature-based (X.509) auth for automation to avoid APIC login-rate thresholds.
</details>

<details><summary><strong>13 · Many FEX Profiles from one definition (caller-side for_each)</strong></summary>

```hcl
locals {
  fex_profiles = {
    "rack12" = { name = "fexprof-rack12", description = "Rack 12 fabric extenders" }
    "rack13" = { name = "fexprof-rack13", description = "Rack 13 fabric extenders" }
  }
}

module "fex_profiles" {
  source   = "git::https://github.com/microsoftexpert/terraform-aci-fex-profile.git?ref=v1.0.0"
  for_each = local.fex_profiles

  fex_profile = each.value
}

output "fex_profile_dns" {
  value = { for k, m in module.fex_profiles : k => m.id }
}
```

> 💡 Instantiate the module with `for_each` to manage a fleet of FEX Profiles from a single, auditable map.
</details>

<details><summary><strong>14 · Reading outputs for downstream wiring</strong></summary>

```hcl
module "fex_profile" {
  source      = "git::https://github.com/microsoftexpert/terraform-aci-fex-profile.git?ref=v1.0.0"
  fex_profile = { name = "fexprof-rack12" }

  fex_bundle_groups = {
    "rack12-bundle" = { name = "rack12-bundle" }
  }
}

output "fex_profile_dn"       { value = module.fex_profile.id }                     # uni/infra/fexprof-fexprof-rack12
output "fex_profile_name"     { value = module.fex_profile.name }
output "fex_bundle_group_dns" { value = module.fex_profile.fex_bundle_group_dns }
```

</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — monitoring policy → FEX Profile → bundle group</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) A fabric monitoring policy the bundle group will reference.
module "monitoring_policy" {
  source            = "git::https://github.com/microsoftexpert/terraform-aci-monitoring-policy.git?ref=v1.0.0"
  monitoring_policy = { name = "fabric-default-monitoring" }
}

# 2) The keystone FEX Profile.
module "fex_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fex-profile.git?ref=v1.0.0"

  fex_profile = {
    name        = "fexprof-rack12"
    description = "FEX profile for rack 12 host-facing extenders"
  }

  # 3) A bundle group bound to the monitoring policy created above.
  fex_bundle_groups = {
    "rack12-bundle" = {
      name                                 = "rack12-bundle"
      relation_infra_rs_mon_fex_infra_pol = module.monitoring_policy.id
    }
  }
}

output "fex_profile_dn" { value = module.fex_profile.id }
```

> 🏗️ One FEX Profile in; a fabric-ready bundle-group grouping out. Any access-policy selector that binds a switch/port block to this FEX takes `module.fex_profile.id` as its `fex_profile_dn` — the profile is the single source of identity for the FEX access-policy grouping.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `fex_profile` | `object({...})` | ✅ | — | The FEX Profile: `name` (required, immutable) plus the metadata tail. |
| `fex_bundle_groups` | `map(object({...}))` | ➖ | `{}` | Bundle groups under the profile, keyed by bundle-group name. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "fex_profile" {
  type = object({
    name        = string                                     # REQUIRED, immutable (force-new), 1-64 chars
    annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker (kept identifiable)
    name_alias  = optional(string, null)                     # GUI display alias
    description = optional(string, null)                     # free-form description
    owner_key   = optional(string, null)                     # client correlation key
    owner_tag   = optional(string, null)                     # client correlation tag
    annotations = optional(map(string), {})                  # tagAnnotation {key,value} pairs as a {key = value} map
    tags        = optional(map(string), {})                  # tagTag {key,value} pairs as a {key = value} map
  })
  # validation: name is 1-64 chars and matches ^[a-zA-Z0-9_.:-]+$ (ACI naming rules)
}

variable "fex_bundle_groups" {
  type = map(object({
    name                                       = string                     # REQUIRED, immutable (force-new), 1-64 chars
    annotation                                 = optional(string, "orchestrator:terraform")
    name_alias                                 = optional(string, null)
    description                                = optional(string, null)
    relation_infra_rs_fex_bndl_grp_to_aggr_if  = optional(set(string), null) # flat relation, set of pcAggrIf DNs
    relation_infra_rs_mon_fex_infra_pol        = optional(string, null)     # flat relation, single monInfraPol DN
  }))
  default = {}
  # validation: every name is 1-64 chars, matches ^[a-zA-Z0-9_.:-]+$, and
  # relation_infra_rs_mon_fex_infra_pol, when set, is non-empty
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | FEX Profile Distinguished Name (`uni/infra/fexprof-{name}`) | Primary cross-module reference — pass as `fex_profile_dn`. |
| `name` | FEX Profile name | For composition / audit. |
| `fex_bundle_group_dns` | Map of bundle-group key → DN | Empty map unless `fex_bundle_groups` is set. |

## 🧠 Architecture Notes

- **One keystone, one child collection.** `aci_fex_profile.this` owns identity and metadata; `aci_fex_bundle_group.this` is a `for_each` over the `fex_bundle_groups` map keyed by the bundle group's own `name` — never `count` — so inserting or removing a bundle group never churns the others.
- **Classic (SDKv2) child, migrated keystone.** The keystone is a migrated (plugin-framework) resource with typed `annotations`/`tags`; the bundle-group child is a classic resource with flat `relation_infra_rs_*` attributes and its own dedicated `fex_profile_dn` parent attribute (not the generic `parent_dn` used on migrated resources). The module honors each resource's real shape rather than forcing a single pattern across both.
- **Flat relations, not typed objects.** `relation_infra_rs_fex_bndl_grp_to_aggr_if` and `relation_infra_rs_mon_fex_infra_pol` are passed straight through as the caller's `set(string)` / `string` — there is no `relation_to_*` nested shape to construct on this classic resource.
- **Unmanaged when empty.** When the keystone's `annotations` / `tags` are empty the module passes `null` rather than an empty list, so it never fights provider-computed state or produces a spurious diff. Bundle-group relations follow the same rule: `null` when the caller sets none.
- **Immutable identity.** `fex_profile.name` and every `fex_bundle_groups[*].name` are force-new: a rename destroys and recreates the object. The `validation` blocks reject names that violate the ACI length/character rules at plan time, not apply time.
- **Secure by omission.** The minimal call preserves the `orchestrator:terraform` annotation and creates no bundle groups — nothing permissive is created by default.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `fex_profile.annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker (e.g. add a team suffix); do not blank it. |
| `annotations` / `tags` | `{}` — no user metadata managed, no spurious diffs | Populate the maps explicitly. |
| `fex_bundle_groups` | `{}` — no bundle group created by default | Add entries keyed by bundle-group name. |
| `relation_infra_rs_fex_bndl_grp_to_aggr_if` / `relation_infra_rs_mon_fex_infra_pol` | `null` — no relation forced per bundle group | Set the relevant field on the bundle-group entry. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — the FEX Profile carries no secret material; credentials are provider config. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves the `fex_profile` and `fex_bundle_groups` object types, runs the name/relation validations, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): DN validation of `relation_infra_rs_fex_bndl_grp_to_aggr_if` / `relation_infra_rs_mon_fex_infra_pol` (server-side `validate_relation_dn`), APIC-side name-collision checks, and the computed DNs returned as `id`.

## 💬 Example Output

```text
$ terraform output
id                    = "uni/infra/fexprof-fexprof-rack12"
name                  = "fexprof-rack12"
fex_bundle_group_dns  = {
  "rack12-bundle" = "uni/infra/fexprof-fexprof-rack12/fexbundle-rack12-bundle"
}
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `fex_profile.name must be 1-64 characters` | Name is empty or too long | Use a 1-64 character name. |
| `fex_profile.name may contain only letters, digits, and the characters _ . : -` | Name has spaces or unsupported characters | Remove spaces/special characters (ACI naming rules). |
| Changing `fex_profile.name` wants to destroy/recreate the profile | `fex_profile.name` is immutable (force-new) | Treat a rename as a migration; expect the profile and its bundle groups to be replaced. |
| Changing a `fex_bundle_groups[*].name` wants to destroy/recreate that bundle group | Bundle-group `name` is immutable (force-new) | Treat a rename as a migration for that entry; other entries in the map are unaffected. |
| Apply fails validating a bundle group's aggregate-interface or monitoring-policy relation | The referenced `pcAggrIf` or `monInfraPol` DN does not exist | Create the target first (or in the same apply); do not disable `validate_relation_dn`. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |
| TLS verification error against the APIC | `insecure = false` (correct) but no CA trust | Install the APIC's CA chain in the caller's trust store rather than reverting to `insecure = true`. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_fex_profile`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/fex_profile)
- Cisco ACI provider — [`aci_fex_bundle_group`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/fex_bundle_group)
- Cisco ACI provider — [provider configuration & authentication](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs)
- Cisco APIC object model — class `infraFexP` (the FEX Profile) and class `infraFexBndlGrp` (its bundle groups).
- Sibling modules: `terraform-aci-attachable-access-entity-profile`, `terraform-aci-vlan-pool`, `terraform-aci-monitoring-policy`, `terraform-aci-leaf-access-bundle-policy-group`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
