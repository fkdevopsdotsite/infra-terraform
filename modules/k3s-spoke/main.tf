locals {
  api_hostname = var.api_hostname != "" ? var.api_hostname : "k3s-${var.cluster_name}.fkdevops.site"
  node_names   = [for i in range(var.node_count) : "${var.cluster_name}-${i + 1}"]
  first_node   = local.node_names[0]
}

# Shared join token for all servers
resource "random_password" "k3s_token" {
  length  = 48
  special = false
}

# Client certificate for the Hub (ArgoCD / KubeVela / Crossplane) – signed by the K3s client CA via
# the first node's bootstrap (see cloud-init: we pre-generate the key/CSR here and let K3s' CA sign).
# Simpler and fully declarative: K3s is started with a pre-provisioned client CA that we own.
resource "tls_private_key" "client_ca" {
  algorithm   = "ECDSA"
  ecdsa_curve = "P256"
}

resource "tls_self_signed_cert" "client_ca" {
  private_key_pem       = tls_private_key.client_ca.private_key_pem
  is_ca_certificate     = true
  validity_period_hours = 87600
  allowed_uses          = ["cert_signing", "crl_signing", "digital_signature", "key_encipherment"]
  subject {
    common_name  = "k3s-client-ca@${var.cluster_name}"
    organization = "fkdevops.site"
  }
}

resource "tls_private_key" "hub_client" {
  algorithm   = "ECDSA"
  ecdsa_curve = "P256"
}

resource "tls_cert_request" "hub_client" {
  private_key_pem = tls_private_key.hub_client.private_key_pem
  subject {
    common_name  = "hub-platform"
    organization = "system:masters"
  }
}

resource "tls_locally_signed_cert" "hub_client" {
  cert_request_pem      = tls_cert_request.hub_client.cert_request_pem
  ca_private_key_pem    = tls_private_key.client_ca.private_key_pem
  ca_cert_pem           = tls_self_signed_cert.client_ca.cert_pem
  validity_period_hours = 17520
  allowed_uses          = ["digital_signature", "key_encipherment", "client_auth"]
}

# Server CA pre-provisioned as well so the Hub can trust the API endpoint without fetching it.
resource "tls_private_key" "server_ca" {
  algorithm   = "ECDSA"
  ecdsa_curve = "P256"
}

resource "tls_self_signed_cert" "server_ca" {
  private_key_pem       = tls_private_key.server_ca.private_key_pem
  is_ca_certificate     = true
  validity_period_hours = 87600
  allowed_uses          = ["cert_signing", "crl_signing", "digital_signature", "key_encipherment"]
  subject {
    common_name  = "k3s-server-ca@${var.cluster_name}"
    organization = "fkdevops.site"
  }
}

resource "libvirt_volume" "base" {
  name   = "k3s-${var.cluster_name}-base.qcow2"
  pool   = var.libvirt_pool
  source = var.base_image_url
  format = "qcow2"
}

resource "libvirt_volume" "root" {
  for_each       = toset(local.node_names)
  name           = "k3s-${each.key}-root.qcow2"
  pool           = var.libvirt_pool
  base_volume_id = libvirt_volume.base.id
  size           = var.vm_disk_gb * 1024 * 1024 * 1024
  format         = "qcow2"
}

resource "libvirt_cloudinit_disk" "node" {
  for_each = toset(local.node_names)
  name     = "k3s-${each.key}-cloudinit.iso"
  pool     = var.libvirt_pool

  user_data = templatefile("${path.module}/cloud-init/user-data.yaml.tftpl", {
    hostname       = each.key
    cluster_name   = var.cluster_name
    is_first       = each.key == local.first_node
    first_node     = local.first_node
    ssh_user       = var.ssh_user
    ssh_public_key = var.ssh_public_key
    timezone       = var.timezone
    k3s_version    = var.k3s_version
    k3s_token      = random_password.k3s_token.result
    tls_sans       = [local.api_hostname, var.cluster_name, local.first_node]
    static_ip      = var.static_ip
    client_ca_crt  = tls_self_signed_cert.client_ca.cert_pem
    client_ca_key  = tls_private_key.client_ca.private_key_pem
    server_ca_crt  = tls_self_signed_cert.server_ca.cert_pem
    server_ca_key  = tls_private_key.server_ca.private_key_pem
  })

  network_config = var.static_ip != "" && each.key == local.first_node ? templatefile("${path.module}/cloud-init/network-config.yaml.tftpl", {
    ip      = var.static_ip
    prefix  = var.static_cidr_prefix
    gateway = var.static_gateway
  }) : null
}

resource "libvirt_domain" "node" {
  for_each   = toset(local.node_names)
  name       = "k3s-${each.key}"
  vcpu       = var.vm_vcpu
  memory     = var.vm_memory_mb
  qemu_agent = true
  autostart  = true

  cpu {
    mode = "host-passthrough"
  }

  cloudinit = libvirt_cloudinit_disk.node[each.key].id

  disk {
    volume_id = libvirt_volume.root[each.key].id
  }

  network_interface {
    network_name   = var.libvirt_network
    hostname       = each.key
    wait_for_lease = true
  }

  console {
    type        = "pty"
    target_port = "0"
    target_type = "serial"
  }
}

locals {
  first_ip   = var.static_ip != "" ? var.static_ip : try(libvirt_domain.node[local.first_node].network_interface[0].addresses[0], "")
  api_server = "https://${local.first_ip}:6443"
}
