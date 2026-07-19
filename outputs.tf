output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the FEX Profile — uni/infra/fexprof-{name}. This is
    the primary cross-module reference for any access-policy object (e.g. an access
    port selector) that binds to this profile.
  EOT
  value       = aci_fex_profile.this.id
}

output "name" {
  description = "The FEX Profile name (infraFexP.name)."
  value       = aci_fex_profile.this.name
}

output "fex_bundle_group_dns" {
  description = "Map of bundle-group key => bundle-group DN (infraFexBndlGrp) for every managed bundle group."
  value       = { for k, g in aci_fex_bundle_group.this : k => g.id }
}
