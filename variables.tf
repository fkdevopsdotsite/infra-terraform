variable "libvirt_uri" {
  description = "Libvirt connection URI (local or remote host)."
  type        = string
  default     = "qemu:///system"
}

variable "libvirt_pool" {
  description = "Existing libvirt storage pool used for all volumes."
  type        = string
  default     = "default"
}

variable "libvirt_network" {
  description = "Existing libvirt network the Hub VM is attached to. 'hostbridge' (br0) puts the VM on the LAN."
  type        = string
  default     = "hostbridge"
}

variable "static_ip" {
  description = "Static IPv4 of the Hub VM. Empty = DHCP. Also published as *.hub.fkdevops.site by external-dns."
  type        = string
  default     = "192.168.1.40"
}

variable "static_cidr_prefix" {
  type    = number
  default = 24
}

variable "static_gateway" {
  type    = string
  default = "192.168.1.1"
}

variable "static_dns" {
  description = "Resolvers for the VM (MikroTik CRS326 serves fkdevops.site)."
  type        = list(string)
  default     = ["192.168.1.254"]
}

variable "vm_name" {
  description = "Libvirt domain name / hostname of the K3s Hub VM."
  type        = string
  default     = "k3s-hub"
}

variable "vm_vcpu" {
  description = "Number of vCPUs."
  type        = number
  default     = 4
}

variable "vm_memory_mb" {
  description = "RAM in MiB."
  type        = number
  default     = 8192
}

variable "vm_disk_gb" {
  description = "Root disk size in GiB."
  type        = number
  default     = 60
}

variable "base_image_url" {
  description = "Cloud image used as the base volume (Ubuntu 24.04 LTS by default)."
  type        = string
  default     = "https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
}

variable "ssh_user" {
  description = "Admin user created by cloud-init."
  type        = string
  default     = "platform"
}

variable "ssh_public_key" {
  description = "SSH public key injected for ssh_user."
  type        = string
}

variable "timezone" {
  description = "VM timezone."
  type        = string
  default     = "Europe/Bratislava"
}

variable "k3s_version" {
  description = "K3s release channel or exact version (e.g. v1.31.4+k3s1)."
  type        = string
  default     = "v1.31.4+k3s1"
}

variable "k3s_extra_tls_sans" {
  description = "Extra TLS SANs (DNS names / IPs) for the K3s API server certificate."
  type        = list(string)
  default     = []
}

variable "argocd_chart_version" {
  description = "argo/argo-cd Helm chart version."
  type        = string
  default     = "10.20.12"
}

variable "bank_vaults_operator_chart_version" {
  description = "bank-vaults vault-operator Helm chart version."
  type        = string
  default     = "1.24.1"
}

variable "gitops_repo_url" {
  description = "Git URL of hub-platform-gitops (ArgoCD App-of-Apps root)."
  type        = string
  default     = "https://github.com/fkdevopsdotsite/hub-platform-gitops.git"
}

variable "gitops_repo_revision" {
  description = "Branch/tag of hub-platform-gitops to track."
  type        = string
  default     = "main"
}

variable "gitops_root_path" {
  description = "Path inside hub-platform-gitops containing the App-of-Apps definitions."
  type        = string
  default     = "bootstrap"
}

variable "gitops_repo_ssh_private_key" {
  description = <<-EOT
    Optional deploy key (read-only) for a PRIVATE hub-platform-gitops repo.
    Stored as an ArgoCD repository Secret by cloud-init. Never commit this value;
    pass it via TF_VAR_gitops_repo_ssh_private_key or a git-ignored *.auto.tfvars.
  EOT
  type        = string
  default     = ""
  sensitive   = true
}
