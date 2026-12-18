output "hub_ip" {
  description = "IPv4 address leased to the K3s Hub VM."
  value       = try(libvirt_domain.hub.network_interface[0].addresses[0], null)
}

output "ssh_command" {
  description = "SSH into the Hub VM."
  value       = "ssh ${var.ssh_user}@${try(libvirt_domain.hub.network_interface[0].addresses[0], "<pending>")}"
}

output "kubeconfig_command" {
  description = "Fetch a ready-to-use kubeconfig."
  value       = "./scripts/get-kubeconfig.sh ${var.ssh_user} ${try(libvirt_domain.hub.network_interface[0].addresses[0], "<pending>")}"
}
