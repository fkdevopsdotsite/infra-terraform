# infra-terraform

Provisions the **K3s Hub VM** on KVM/Libvirt and bootstraps the GitOps control plane:

```text
libvirt (dmacvicar/libvirt)
└── k3s-hub VM (Ubuntu 24.04 cloud image, 4 vCPU / 8 GiB / 60 GiB)
    └── cloud-init
        ├── K3s server (traefik kept, servicelb disabled)
        ├── Bank-Vaults operator  (Helm, ns vault-system)
        ├── ArgoCD                (Helm, ns argocd)
        └── Application "hub-platform-root" -> hub-platform-gitops/bootstrap (App-of-Apps)
```

Everything after the root `Application` is reconciled by ArgoCD from
[`hub-platform-gitops`](https://github.com/fkdevopsdotsite/hub-platform-gitops) according to the
sync waves defined in `SPECIFICATION.md`. This repository intentionally does **not** manage any
platform component beyond the bootstrap.

## Prerequisites

| Tool | Notes |
|------|-------|
| Terraform >= 1.6 | or OpenTofu |
| libvirt + QEMU/KVM | user must be in the `libvirt` group (or use `sudo`) |
| Storage pool `default` | `virsh pool-list` |
| Network `hostbridge` (bridge to `br0`/LAN) | `virsh net-list`; VM gets static `192.168.1.40` via cloud-init network-config |
| SSH key pair | public key goes into `ssh_public_key` |

## Usage

```bash
cp terraform.tfvars.example terraform.tfvars   # edit ssh_public_key at minimum
terraform init
terraform plan
terraform apply
```

Cloud-init runs for ~5–8 minutes after the VM boots. Follow progress:

```bash
ssh platform@$(terraform output -raw hub_ip) sudo tail -f /var/log/k3s-hub-bootstrap.log
```

Fetch the kubeconfig once `/opt/bootstrap/.done` exists:

```bash
$(terraform output -raw kubeconfig_command)
export KUBECONFIG=~/.kube/k3s-hub.yaml
kubectl get applications -n argocd
```

## Private GitOps repository

If `hub-platform-gitops` is private, provide a **read-only deploy key** without storing it in Git:

```bash
export TF_VAR_gitops_repo_ssh_private_key="$(cat ~/.ssh/argocd_deploy_key)"
terraform apply
```

Cloud-init creates the ArgoCD repository `Secret` and shreds the temporary file afterwards.

## Inputs

See [`variables.tf`](./variables.tf). Most relevant:

| Variable | Default | Description |
|----------|---------|-------------|
| `vm_vcpu` / `vm_memory_mb` / `vm_disk_gb` | `4` / `8192` / `60` | VM sizing |
| `libvirt_network` | `hostbridge` | libvirt network (bridge to LAN) |
| `static_ip` / `static_cidr_prefix` / `static_gateway` / `static_dns` | `192.168.1.40` / `24` / `192.168.1.1` / `[192.168.1.254]` | static addressing; `static_ip=""` falls back to DHCP |
| `base_image_url` | Ubuntu 24.04 noble cloud image | Base qcow2 |
| `k3s_version` | `v1.31.4+k3s1` | K3s release |
| `k3s_extra_tls_sans` | `[]` | Extra API-server SANs (public DNS, VIP) |
| `argocd_chart_version` | `10.20.12` | argo/argo-cd chart |
| `bank_vaults_operator_chart_version` | `1.24.1` | vault-operator chart |
| `gitops_repo_url` / `gitops_repo_revision` / `gitops_root_path` | hub-platform-gitops `main` `bootstrap` | Root App-of-Apps source |

## Outputs

- `hub_ip` – address of the VM (static or DHCP lease)
- `ssh_command` – ready-to-copy SSH command
- `kubeconfig_command` – fetches kubeconfig via `scripts/get-kubeconfig.sh`

## Destroy

```bash
terraform destroy
```

Spoke clusters are created by Crossplane (`XK3sCluster` → `provider-terraform` →
[`modules/k3s-spoke`](./modules/k3s-spoke)) and are **not** part of this root module's state; delete
them through their `XK3sCluster` resources.
