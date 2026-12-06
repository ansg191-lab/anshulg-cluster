# Copyright (c) 2026. Anshul Gupta
# All rights reserved.

output "auth_static_ip" {
  description = "The static IP address of auth.anshulg.com"
  value = {
    ipv4 = module.gcp.kanidm_static_ip
    ipv6 = module.gcp.kanidm_static_ipv6
  }
}

# Hermes output
output "hermes_static_ip" {
  description = "The static IP address of hermes.anshulg.com"
  value = {
    ipv4 = module.gcp.hermes_static_ip
    ipv6 = module.gcp.hermes_static_ipv6
  }
}

output "vault_hostname" {
  description = "The hostname of vault"
  value       = module.vault.fqdn
}

output "vault_static_ip" {
  description = "The static IP address of vault"
  value = {
    ipv4 = module.vault.ipv4
    ipv6 = module.vault.ipv6
  }
}

output "auth_new_hostname" {
  description = "The hostname of the new auth server"
  value       = module.auth.fqdn
}

output "auth_new_static_ip" {
  description = "The static IP address of the new auth server"
  value = {
    ipv4 = module.auth.ipv4
    ipv6 = module.auth.ipv6
  }
}

output "service_accounts" {
  description = "Service account emails by purpose"
  value       = module.gcp.service_accounts
}

output "bucket_names" {
  description = "Storage bucket names by purpose"
  value       = module.gcp.bucket_names
}

output "bucket_urls" {
  description = "Storage bucket URLs"
  value       = module.gcp.bucket_urls
}

output "vault_pki_int_csr" {
  description = "CSR for the Vault intermediate CA (see modules/vault/pki.tf)"
  value       = module.vault_setup.pki_int_csr
}
