# SCOPE.md — terraform-aci-fex-profile

## Design intent

This module manages a Cisco ACI **FEX Profile** (`aci_fex_profile`, class `infraFexP`, DN
`uni/infra/fexprof-{name}`) together with the **FEX bundle groups** created under it, so a fabric team's
fabric-extender access-policy grouping is authored, versioned, and reviewed as one unit. The FEX Profile is
a fabric access-policy object under `uni/infra` — not a tenant object — and owns no configuration of its
own beyond identity, metadata, and the bundle groups nested under its DN. Bundle groups
(`aci_fex_bundle_group`) are meaningless on their own — each exists only to associate a fabric-facing
aggregate interface (and optionally a monitoring policy) with a FEX Profile — so they live here, sized with
`for_each` rather than as a separate module.

## In scope

- `aci_fex_profile.this` — the FEX Profile (single keystone). Includes the metadata tail (`annotation`,
  `name_alias`, `description`, `owner_key`, `owner_tag`) and the `annotations` / `tags` key-value lists.
- `aci_fex_bundle_group.this` — bundle groups under the profile, created with `for_each` over a typed
  `fex_bundle_groups` map keyed by a stable natural key (the bundle group's own `name`), including the flat
  `relation_infra_rs_fex_bndl_grp_to_aggr_if` and `relation_infra_rs_mon_fex_infra_pol` relations.

## Out of scope / consumed by DN

- The port-channel aggregate interface(s) (`pcAggrIf`) referenced by
  `relation_infra_rs_fex_bndl_grp_to_aggr_if` — owned by the access-policy interface-profile modules
  (e.g. leaf interface profile / access bundle policy group) and consumed here **by DN**.
- Any monitoring policy referenced by `relation_infra_rs_mon_fex_infra_pol` — owned by
  `terraform-aci-monitoring-policy` and consumed **by DN**.
- Anything that consumes this profile — e.g. an access port selector binding a FEX Profile to a switch/port
  block — is owned by its own module and consumes this profile's `id` by reference.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `fex_profile` | `object({...})` | caller (name + metadata tail) |
| `fex_bundle_groups` | `map(object({...}))` | caller (name + metadata + relations, keyed by bundle-group name) |

The FEX Profile is a fabric access-policy object — it takes **no** parent DN (it sits directly under
`uni/infra`), and it never takes credentials or the APIC URL (those are provider/caller configuration).

## 🔑 Required APIC Roles & Privileges

- Role `access-admin` (or a custom role with **fabric access-policy** write privilege) scoped to the `all`
  security domain, to create/modify the FEX Profile and its bundle groups — fabric access policy is a
  fabric-wide construct, not tenant-scoped.
- **Read** on the port-channel aggregate interface(s) referenced by
  `relation_infra_rs_fex_bndl_grp_to_aggr_if` and on the monitoring policy referenced by
  `relation_infra_rs_mon_fex_infra_pol`.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, configured and
  authenticated by the caller (never in this module).
- In production, the provider set with `insecure = false` and proper CA trust (the provider default
  `insecure = true` is not a safe steady state).
- Any aggregate interface referenced by `relation_infra_rs_fex_bndl_grp_to_aggr_if` and any monitoring
  policy referenced by `relation_infra_rs_mon_fex_infra_pol` must exist so the provider's DN validation
  passes.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | FEX Profile DN (`uni/infra/fexprof-{name}`) | access port selectors and other access-policy objects that bind to this profile |
| `name` | FEX Profile name | composition / audit |
| `fex_bundle_group_dns` | Map of bundle-group key → bundle-group DN | audits / downstream reference |

## Provider gotchas

- `fex_profile.name` is immutable (force-new) — a rename replaces the profile and, server-side, everything
  under its DN, including its bundle groups.
- `aci_fex_profile` is a migrated (plugin-framework) resource: `annotations` / `tags` are typed
  `{key, value}` lists, assigned with `=`, not HCL block stanzas.
- `aci_fex_bundle_group` is a classic (SDKv2) resource: it exposes flat `relation_infra_rs_*` attributes
  (not typed `relation_to_*` objects) and its own dedicated parent attribute, `fex_profile_dn` — there is no
  generic `parent_dn` on this resource, so `fex_profile_dn` is the correct (and only) way to wire the
  parent, not a deprecated alternative.
- `relation_infra_rs_fex_bndl_grp_to_aggr_if` is a **set of DN strings** (cardinality `ONE_TO_M` to class
  `pcAggrIf`); `relation_infra_rs_mon_fex_infra_pol` is a **single DN string** (cardinality `N_TO_ONE` to
  class `monInfraPol`). Neither is a typed nested object — both are flat, per the classic resource shape.
- `validate_relation_dn` (provider default `true`) fails apply if either relation points at a DN that does
  not exist — fix the missing aggregate interface or monitoring policy rather than disabling validation.

## Design decisions

- Per this module suite's composite convention, the keystone is `aci_fex_profile.this` and bundle groups
  are a `for_each` map keyed by a stable natural key (never `count`), so adding a bundle group never churns
  the set.
- Per this suite's scope convention, the FEX Profile takes no parent DN — it is a fabric access-policy
  object under `uni/infra`, and authentication/URL remain the caller's provider configuration.
- Per this suite's secure-by-default convention, the minimal call preserves the `orchestrator:terraform`
  annotation, manages no user metadata, and creates no bundle groups or relations — nothing permissive by
  omission.
- Per this suite's type-is-the-contract convention, `annotations` / `tags` are accepted as `{key = value}`
  maps and converted to the provider's list shape, and every name is length/character validated at plan
  time.
- Per this suite's identity convention, the profile `id` (its DN) is emitted first, followed by a map of
  bundle-group DNs, for downstream wiring.
