variable "fex_profile" {
  description = <<-EOT
    The FEX Profile to manage (resource aci_fex_profile, class infraFexP,
    DN uni/infra/fexprof-{name}).

    A FEX Profile is a fabric access-policy object that groups the fabric
    extender (FEX) bundle-group associations used by access (interface)
    policies to bind fabric ports to fabric extenders. It is a fabric access
    object under uni/infra, not a tenant object, so it takes no parent DN. The
    minimal call (only `name`) produces the safe object: the Terraform
    orchestrator annotation is preserved and no bundle group is created.

    object({
      name        = string                                     # REQUIRED. FEX Profile name; immutable — a change forces replacement. 1-64 chars.
      annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias  = optional(string, null)                     # Display alias shown in the APIC GUI.
      description = optional(string, null)                     # Free-form description.
      owner_key   = optional(string, null)                     # Client key for entity correlation.
      owner_tag   = optional(string, null)                     # Client tag (e.g. who/what created the object).
      annotations = optional(map(string), {})                  # ACI tagAnnotation {key,value} pairs, given as a {key = value} map. Empty manages none.
      tags        = optional(map(string), {})                  # ACI tagTag {key,value} pairs, given as a {key = value} map. Empty manages none.
    })
  EOT

  type = object({
    name        = string
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
    owner_key   = optional(string, null)
    owner_tag   = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  })

  validation {
    condition     = length(var.fex_profile.name) >= 1 && length(var.fex_profile.name) <= 64
    error_message = "fex_profile.name must be 1-64 characters (the ACI managed-object name limit)."
  }

  validation {
    condition     = can(regex("^[a-zA-Z0-9_.:-]+$", var.fex_profile.name))
    error_message = "fex_profile.name may contain only letters, digits, and the characters _ . : - (ACI naming rules; no spaces)."
  }
}

variable "fex_bundle_groups" {
  description = <<-EOT
    FEX bundle groups under this FEX Profile (resource aci_fex_bundle_group,
    class infraFexBndlGrp — inferred from the ACI object model's infra
    bundle-group naming convention; the provider's classic-era doc for this
    resource does not print an explicit class name), as a map keyed by a
    stable natural key — the bundle group's own `name`. Empty (the default)
    creates no bundle groups.

    A bundle group is the association point that binds fabric-facing
    interface (port-channel/aggregate-interface) policy to a fabric extender
    under this profile, and optionally a monitoring policy.

    map(object({
      name                                       = string                     # REQUIRED. Bundle group name; immutable — a change forces replacement. 1-64 chars.
      annotation                                  = optional(string, "orchestrator:terraform") # ACI annotation marker.
      name_alias                                  = optional(string, null)     # Display alias shown in the APIC GUI.
      description                                 = optional(string, null)    # Free-form description.
      relation_infra_rs_fex_bndl_grp_to_aggr_if    = optional(set(string), null) # Flat relation (infraRsFexBndlGrpToAggrIf) to one or more port-channel aggregate-interface DNs (class pcAggrIf). null (default) manages no relation.
      relation_infra_rs_mon_fex_infra_pol          = optional(string, null)      # Flat relation (infraRsMonFexInfraPol) to a monitoring policy DN (class monInfraPol), by DN. null (default) manages no relation.
    }))
  EOT

  type = map(object({
    name                                      = string
    annotation                                = optional(string, "orchestrator:terraform")
    name_alias                                = optional(string, null)
    description                               = optional(string, null)
    relation_infra_rs_fex_bndl_grp_to_aggr_if = optional(set(string), null)
    relation_infra_rs_mon_fex_infra_pol       = optional(string, null)
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, g in var.fex_bundle_groups : length(g.name) >= 1 && length(g.name) <= 64
    ])
    error_message = "Every fex_bundle_groups[*].name must be 1-64 characters (the ACI managed-object name limit)."
  }

  validation {
    condition = alltrue([
      for k, g in var.fex_bundle_groups : can(regex("^[a-zA-Z0-9_.:-]+$", g.name))
    ])
    error_message = "Every fex_bundle_groups[*].name may contain only letters, digits, and the characters _ . : - (ACI naming rules; no spaces)."
  }

  validation {
    condition = alltrue([
      for k, g in var.fex_bundle_groups : g.relation_infra_rs_mon_fex_infra_pol == null || length(g.relation_infra_rs_mon_fex_infra_pol) > 0
    ])
    error_message = "Every fex_bundle_groups[*].relation_infra_rs_mon_fex_infra_pol, when set, must be a non-empty monitoring-policy DN."
  }
}
