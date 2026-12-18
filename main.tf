locals {
  cloud_init_user_data = templatefile("${path.module}/cloud-init/user-data.yaml.tftpl", {
    hostname                           = var.vm_name
    ssh_user                           = var.ssh_user
    ssh_public_key                     = var.ssh_public_key
    timezone                           = var.timezone
    k3s_version                        = var.k3s_version
    k3s_tls_sans                       = concat([var.vm_name], var.k3s_extra_tls_sans)
    argocd_chart_version               = var.argocd_chart_version
    bank_vaults_operator_chart_version = var.bank_vaults_operator_chart_version
    gitops_repo_url                    = var.gitops_repo_url
    gitops_repo_revision               = var.gitops_repo_revision
    gitops_root_path                   = var.gitops_root_path
    gitops_repo_ssh_private_key        = var.gitops_repo_ssh_private_key
  })
}

# Immutable base cloud image, downloaded once into the pool.
resource "libvirt_volume" "base" {
  name   = "${var.vm_name}-base.qcow2"
  pool   = var.libvirt_pool
  source = var.base_image_url
  format = "qcow2"
}

# Copy-on-write root disk layered on the base image and resized.
resource "libvirt_volume" "root" {
  name           = "${var.vm_name}-root.qcow2"
  pool           = var.libvirt_pool
  base_volume_id = libvirt_volume.base.id
  size           = var.vm_disk_gb * 1024 * 1024 * 1024
  format         = "qcow2"
}

resource "libvirt_cloudinit_disk" "hub" {
  name      = "${var.vm_name}-cloudinit.iso"
  pool      = var.libvirt_pool
  user_data = local.cloud_init_user_data
}

resource "libvirt_domain" "hub" {
  name       = var.vm_name
  vcpu       = var.vm_vcpu
  memory     = var.vm_memory_mb
  qemu_agent = true
  autostart  = true

  cpu {
    mode = "host-passthrough"
  }

  cloudinit = libvirt_cloudinit_disk.hub.id

  disk {
    volume_id = libvirt_volume.root.id
  }

  network_interface {
    network_name   = var.libvirt_network
    wait_for_lease = true
  }

  console {
    type        = "pty"
    target_port = "0"
    target_type = "serial"
  }

  graphics {
    type        = "vnc"
    listen_type = "address"
    autoport    = true
  }
}
