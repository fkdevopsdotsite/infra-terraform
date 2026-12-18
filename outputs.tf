locals {
  hub_ip = var.static_ip != "" ? var.static_ip : try(libvirt_domain.hub.network_interface[0].addresses[0], null)
}

output "hub_ip" {
  description = "IPv4 address of the K3s Hub VM (static or DHCP lease)."
  value       = local.hub_ip
}

output "ssh_command" {
  description = "SSH into the Hub VM."
  value       = "ssh ${var.ssh_user}@${coalesce(local.hub_ip, "<pending>")}"
}

output "kubeconfig_command" {
  description = "Fetch a ready-to-use kubeconfig."
  value       = "./scripts/get-kubeconfig.sh ${var.ssh_user} ${coalesce(local.hub_ip, "<pending>")}"
}
