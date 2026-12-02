# 11 - VM backup and restore with Azure Backup

Protects a Linux VM with **Azure Backup** (Recovery Services vault + daily policy),
then proves recovery three ways: **single-file recovery**, **full VM restore**, and
**soft delete** of the backups themselves.

Lab 10 covers the other half of resilience: **disaster recovery** with Site Recovery.

| | Backup (this lab) | DR (lab 10) |
|---|---|---|
| Protects against | Deletion, corruption, ransomware, bad changes | Loss of a whole region or site |
| Recovery point | Daily, kept 7 days / 4 weeks / 3 months | Minutes behind (continuous replication) |
| Recovery | Restore files, disks or a whole VM | Fail over to a running copy in another region |

## What it builds
- Resource group, private VNet/subnet (no public IP)
- Ubuntu 24.04 VM (`Standard_D2s_v5`) with test data in `/data/important`
- Recovery Services vault (LRS, soft delete on)
- Backup policy: daily 22:00, retain 7 daily, 4 weekly, 3 monthly, 2-day instant restore
- The VM enrolled in that policy

## Run it
```bash
terraform init -backend-config=backend.hcl
terraform plan -out tfplan
terraform apply tfplan
```

## Exercises

**1. Take a backup now** (rather than waiting for 22:00):
```bash
RG=rg-bkp-lab; VAULT=rsv-bkp-lab; VM=vm-bkp-01
az backup protection backup-now -g $RG -v $VAULT \
  --container-name $VM --item-name $VM --backup-management-type AzureIaasVM \
  --retain-until $(date -v+7d +%d-%m-%Y)
az backup job list -g $RG -v $VAULT -o table   # wait for "Completed"
```

**2. "Lose" a file**, using Run command (no SSH or public IP needed):
```bash
az vm run-command invoke -g $RG -n $VM --command-id RunShellScript \
  --scripts "rm -f /data/important/payroll.csv; ls -la /data/important"
```

**3. File recovery** - Portal: vault > Backup items > Azure Virtual Machine > vm-bkp-01 >
**File Recovery**. Choose the recovery point, download the script, run it on the VM
(it mounts the backup as a disk), copy `payroll.csv` back, then **Unmount disks**.

**4. Full VM restore** - Portal: backup item > **Restore VM** > **Create new** >
name `vm-bkp-01-restored`, same VNet/subnet, staging location = a storage account
in the RG. Check the restored VM has the data, then delete it.

**5. Soft delete** - Portal: backup item > **Stop backup** > *Delete backup data*.
The item shows as **soft deleted** for 14 days; choose **Undelete** to bring it back.
This is what protects backups from an attacker with admin rights.

## Tear down (the gotcha)
A vault won't delete while it holds backups, and soft delete keeps deleted backups
for 14 days. The provider settings in `providers.tf` stop protection and purge items
on destroy. If destroy still fails because of soft-deleted items:
```bash
terraform apply -var soft_delete_enabled=false   # turn soft delete off first
terraform destroy
```
(Any items already in the soft-deleted state must be undeleted then deleted again,
or left to expire, before the vault can go.)

## Production notes
- Use **GeoRedundant** vault storage + **cross-region restore** for region-level backup recovery
- Turn on **immutability** and **multi-user authorisation** for ransomware resilience
- Tier policies by business need (e.g. tier 1 hourly/enhanced, tier 3 weekly)
- **Test restores regularly** - a backup that has never been restored is a hope, not a plan

## Lessons learned
- *(add the real problems you hit here when you run it)*
