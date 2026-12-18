variable "cluster_name" {
  description = "Spoke cluster name (dev|test|prod|…). Hostnames: <cluster_name>-<n>; apps: *.apps.<cluster_name>.fkdevops.site"
  type        = string
  validation {
    condition     = can(regex("^[a-z0-9](?:[a-z0-9-]{0,30}[a-z0-9])?$", var.cluster_name))
    error_message = "cluster_name must be lowercase alphanumeric/hyphen."
  }
}

variable "node_count" {
  description = "Number of K3s server nodes (1 = single node, 3 = embedded etcd HA)."
  type        = number
  default     = 1
  validation {
    condition     = var.node_count == 1 || var.node_count >= 3
    error_message = "node_count must be 1 or >= 3 (etcd quorum)."
  }
}

variable "vm_vcpu" {
  type    = number
  default = 4
}

variable "vm_memory_mb" {
  type    = number
  default = 8192
}

variable "vm_disk_gb" {
  type    = number
  default = 60
}

variable "k3s_version" {
  type    = string
  default = "v1.31.4+k3s1"
}

variable "static_ip" {
  description = "Optional static IPv4 for node 1 (also the ingress address). Empty = DHCP."
  type        = string
  default     = ""
}

variable "static_cidr_prefix" {
  type    = number
  default = 24
}

variable "static_gateway" {
  type    = string
  default = ""
}

variable "libvirt_pool" {
  type    = string
  default = "default"
}

variable "libvirt_network" {
  type    = string
  default = "default"
}

variable "base_image_url" {
  type    = string
  default = "https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
}

variable "ssh_user" {
  type    = string
  default = "platform"
}

variable "ssh_public_key" {
  description = "Platform admin public key (break-glass SSH)."
  type        = string
}

variable "timezone" {
  type    = string
  default = "Europe/Bratislava"
}

variable "api_hostname" {
  description = "DNS name for the API server, added to TLS SANs. Default k3s-<cluster_name>.fkdevops.site."
  type        = string
  default     = ""
}
