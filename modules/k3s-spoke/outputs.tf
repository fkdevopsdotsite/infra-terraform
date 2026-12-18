output "cluster_name" {
  value = var.cluster_name
}

output "api_server" {
  description = "Kubernetes API endpoint (first node)."
  value       = local.api_server
}

output "ingress_ip" {
  description = "Address published as *.apps.<cluster>.fkdevops.site (Traefik on node 1)."
  value       = local.first_ip
}

output "node_ips" {
  value = { for n, d in libvirt_domain.node : n => try(d.network_interface[0].addresses[0], null) }
}

output "ca_crt" {
  description = "Server CA (PEM) – trust anchor for the API endpoint."
  value       = tls_self_signed_cert.server_ca.cert_pem
}

output "client_crt" {
  description = "Hub client certificate (system:masters), PEM."
  value       = tls_locally_signed_cert.hub_client.cert_pem
  sensitive   = true
}

output "client_key" {
  description = "Hub client private key, PEM."
  value       = tls_private_key.hub_client.private_key_pem
  sensitive   = true
}

output "kubeconfig" {
  description = "Ready-to-use kubeconfig for the Hub (ArgoCD cluster secret / provider-kubernetes)."
  sensitive   = true
  value = yamlencode({
    apiVersion      = "v1"
    kind            = "Config"
    current-context = var.cluster_name
    clusters = [{
      name = var.cluster_name
      cluster = {
        server                     = local.api_server
        certificate-authority-data = base64encode(tls_self_signed_cert.server_ca.cert_pem)
      }
    }]
    users = [{
      name = "hub-platform"
      user = {
        client-certificate-data = base64encode(tls_locally_signed_cert.hub_client.cert_pem)
        client-key-data         = base64encode(tls_private_key.hub_client.private_key_pem)
      }
    }]
    contexts = [{
      name    = var.cluster_name
      context = { cluster = var.cluster_name, user = "hub-platform" }
    }]
  })
}
