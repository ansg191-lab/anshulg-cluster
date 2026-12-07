module "gcp" {
  source = "./modules/gcp"
}

module "vault_setup" {
  source = "./modules/vault"

  ca_location  = module.gcp.ca_location
  ca_pool_name = module.gcp.ca_pool_name
  ca_name      = module.gcp.ca_name

  auth_server_service_account = module.auth.service_account.email
}

module "vault" {
  source = "./modules/instance"

  role         = "vt"
  index        = 1
  machine_type = "n4a-standard-1"
  region       = "us-west1"
  zone         = "us-west1-c"

  boot_disk_os      = "debian-13-arm64"
  boot_disk_project = "debian-cloud"
  boot_disk_size_gb = 50
  boot_disk_type    = "hyperdisk-balanced"

  allowed_tcp_ports = [80, 443]
  allowed_udp_ports = [443]
  ssh_allowed_ips   = ["72.219.136.19/32"]

  create_service_account = true
}

# New auth (KanIDM) server, replacing the openSUSE kanidm-instance in modules/gcp
module "auth" {
  source = "./modules/instance"

  role         = "id"
  index        = 1
  machine_type = "n4a-standard-1"
  region       = "us-west1"
  zone         = "us-west1-c"

  boot_disk_os      = "debian-13-arm64"
  boot_disk_project = "debian-cloud"
  boot_disk_size_gb = 20
  boot_disk_type    = "hyperdisk-balanced"

  # HTTP, HTTPS, LDAPS & HTTP/3
  allowed_tcp_ports = [80, 443, 636]
  allowed_udp_ports = [443]
  ssh_allowed_ips   = ["72.219.136.19/32"]

  create_service_account = true
}

# Create a KMS key ring
resource "google_kms_key_ring" "key_ring" {
  name     = "vault-ring"
  location = "us-west1"
}

# Create a crypto key for the key ring
resource "google_kms_crypto_key" "crypto_key" {
  name            = "vault-key"
  key_ring        = google_kms_key_ring.key_ring.id
  rotation_period = "7776000s"
  purpose         = "ENCRYPT_DECRYPT"

  version_template {
    algorithm        = "GOOGLE_SYMMETRIC_ENCRYPTION"
    protection_level = "HSM"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_kms_crypto_key_iam_member" "vault_encrypter_decrypter" {
  crypto_key_id = google_kms_crypto_key.crypto_key.id
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member        = module.vault.service_account.member
}

resource "google_kms_crypto_key_iam_member" "vault_viewer" {
  crypto_key_id = google_kms_crypto_key.crypto_key.id
  role          = "roles/cloudkms.viewer"
  member        = module.vault.service_account.member
}

# Permissions Vault's GCP auth backend needs to verify logins
# https://developer.hashicorp.com/vault/docs/auth/gcp#required-gcp-permissions
resource "google_project_iam_custom_role" "vault_gcp_auth" {
  role_id     = "vaultGcpAuth"
  title       = "Vault GCP Auth"
  description = "Lets Vault verify service accounts and GCE instances for GCP auth"
  permissions = [
    # iam-type roles
    "iam.serviceAccounts.get",
    "iam.serviceAccountKeys.get",
    # gce-type roles
    "compute.instances.get",
    "compute.instanceGroups.list",
  ]
}

resource "google_project_iam_member" "vault_gcp_auth" {
  project = google_project_iam_custom_role.vault_gcp_auth.project
  role    = google_project_iam_custom_role.vault_gcp_auth.id
  member  = module.vault.service_account.member
}
