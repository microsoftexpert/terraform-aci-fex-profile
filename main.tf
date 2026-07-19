# ── Keystone: the FEX Profile ────────────────────────────────────────────────────
# The FEX Profile (infraFexP) is a fabric access-policy object; its id is the
# Distinguished Name uni/infra/fexprof-{name}. It has no parent DN — it sits
# directly under uni/infra. `name` is immutable — a change forces a new profile.
resource "aci_fex_profile" "this" {
  name = var.fex_profile.name

  annotation  = var.fex_profile.annotation
  name_alias  = var.fex_profile.name_alias
  description = var.fex_profile.description
  owner_key   = var.fex_profile.owner_key
  owner_tag   = var.fex_profile.owner_tag

  # ACI metadata lists (tagAnnotation / tagTag). Accepted as {key = value} maps for
  # ergonomics and converted to the provider's {key, value} object shape. Left
  # unmanaged (null) when empty so the module never fights provider-computed state.
  annotations = length(var.fex_profile.annotations) > 0 ? [
    for k, v in var.fex_profile.annotations : { key = k, value = v }
  ] : null
  tags = length(var.fex_profile.tags) > 0 ? [
    for k, v in var.fex_profile.tags : { key = k, value = v }
  ] : null
}

# ── Children: FEX bundle groups ─────────────────────────────────────────────────
# One aci_fex_bundle_group (infraFexBndlGrp) per entry, iterated with for_each over
# a keyed map so inserts/removals never churn the whole set and addressing is
# stable. Each bundle group is created under the profile via fex_profile_dn — this
# classic (SDKv2) resource exposes fex_profile_dn as its own dedicated parent
# attribute rather than the generic parent_dn used by migrated resources.
resource "aci_fex_bundle_group" "this" {
  for_each = var.fex_bundle_groups

  fex_profile_dn = aci_fex_profile.this.id
  name           = each.value.name

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description

  # Flat relation attributes (classic resource shape) — relation_infra_rs_* fields,
  # not typed relation_to_* objects. null leaves each relation unmanaged.
  relation_infra_rs_fex_bndl_grp_to_aggr_if = each.value.relation_infra_rs_fex_bndl_grp_to_aggr_if
  relation_infra_rs_mon_fex_infra_pol       = each.value.relation_infra_rs_mon_fex_infra_pol
}
