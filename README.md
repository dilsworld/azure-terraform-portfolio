# Azure Terraform Portfolio

Hands-on Azure infrastructure built with Terraform, progressing from a single VM
to modular multi-environment platforms, hub-and-spoke networking, AKS and hybrid
monitoring with Azure Arc. Built in my own Azure subscription (UK South).

| # | Project | What it demonstrates |
|---|---|---|
| 00 | [Landing zone](00-landing-zone) | CAF-style management groups, Azure Policy guardrails, central Log Analytics, hub-and-spoke with Private DNS, RBAC at MG scope |
| 01 | [Single VM](01-vm-single) | Core building blocks: RG, VNet, subnet, NSG, public IP, Linux VM |
| 02 | [Multiple VMs with for_each](02-vm-multi-foreach) | Refactoring repeated resources into a map-driven `for_each` |
| 03 | [VM Scale Set with autoscale](03-vmss-autoscale) | VMSS, CPU-based scale-out/scale-in rules |
| 04 | [Three-tier web platform](04-webapp-vmss-sql) | Load balancer, VMSS, Azure SQL via Private Endpoint, Key Vault, Log Analytics |
| 05 | [Same platform as modules](05-webapp-vmss-sql-modules) | Reusable modules, separate prod/test deployments, remote state |
| 06 | [Hub-and-spoke with Bastion](06-hub-spoke-bastion) | Hub VNet, peered spokes, Azure Bastion, NSGs allowing SSH only from Bastion |
| 07 | [AKS cluster](07-aks-cluster) | System/user node pools, autoscaling, Azure CNI Overlay + Cilium, Entra ID RBAC, Container Insights |
| 08 | [Azure Arc monitoring](08-arc-monitoring) | Arc-enabled on-prem server, Azure Monitor Agent, Data Collection Rule to Log Analytics |
| 09 | [Persistent web + CI/CD](09-web-persistent-data) | Stateful/stateless layer split, remote state, GitHub Actions with OIDC (no stored secrets) |
| 10 | [VM disaster recovery](10-vm-dr-site-recovery) | Azure Site Recovery UK South to UK West, replication policy (RPO), network mapping, test failover into an isolated VNet |
| 11 | [VM backup and restore](11-vm-backup) | Azure Backup vault and policy, file-level recovery, full VM restore, soft delete against ransomware |

## Practices used throughout

- **No secrets in code:** SSH keys only; generated passwords stored in Key Vault;
  state and `tfvars` files excluded from Git
- **Least exposure:** SSH limited to a single /32 or to the Bastion subnet only
- **Pinned providers** and committed lock files for repeatable builds. Labs 02 and
  03 were rebuilt on the azurerm v5 provider; the others are pinned to v4
- **CI/CD:** projects 00, 01 and 09 run through GitHub Actions (plan on pull
  request, apply after approval, OIDC login); the rest are run locally from the CLI
- **Destroy after use:** every lab is torn down when finished to control cost

## Running any project

Every project has a `terraform.tfvars.example` showing the variables it needs.

```bash
az login
cd <project>
cp terraform.tfvars.example terraform.tfvars   # then fill in your values
terraform init
terraform plan
terraform apply
terraform destroy
```

Projects 00, 09, 10 and 11 have their own step-by-step instructions in their
READMEs (remote state, bootstrap order, failover and restore exercises).

Projects 01 to 05, 10 and 11 take the subscription from `az login` (or
`ARM_SUBSCRIPTION_ID`); 06 to 08 also need `subscription_id` set in
`terraform.tfvars`. Project 05 is run
from `deployments/project1/prod` or `test`, with
`terraform init -backend-config=prod.hcl` (or `test.hcl`). Project 01's
`backend.hcl` is used by its pipeline; for a local run, use
`terraform init -backend-config=backend.hcl` with access to that storage account.
