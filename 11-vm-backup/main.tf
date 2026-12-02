# main.tf - a small Linux VM protected by Azure Backup

resource "azurerm_resource_group" "rg" {
  name     = "rg-${var.prefix}-lab"
  location = var.location
  tags     = { env = "lab", lab = "11-vm-backup" }
}

# --- Network (private only: connect with Bastion Developer or Run command) ---
resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-${var.prefix}"
  address_space       = ["10.60.0.0/16"]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}

resource "azurerm_subnet" "snet" {
  name                 = "snet-servers"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.60.1.0/24"]
}

resource "azurerm_network_interface" "nic" {
  name                = "nic-${var.prefix}-vm01"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.snet.id
    private_ip_address_allocation = "Dynamic"
  }
}

# --- The VM to protect ---
resource "azurerm_linux_virtual_machine" "vm" {
  name                  = "vm-${var.prefix}-01"
  resource_group_name   = azurerm_resource_group.rg.name
  location              = azurerm_resource_group.rg.location
  size                  = var.vm_size
  admin_username        = "azureuser"
  network_interface_ids = [azurerm_network_interface.nic.id]

  admin_ssh_key {
    username   = "azureuser"
    public_key = file(pathexpand(var.ssh_public_key_path))
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  # Creates some "important data" to delete and recover later
  custom_data = base64encode(<<-EOT
    #cloud-config
    write_files:
      - path: /data/important/payroll.csv
        content: |
          id,name,amount
          1,Test User,1000
      - path: /data/important/readme.txt
        content: |
          If you can read this after a restore, the backup worked.
  EOT
  )
}

# --- Backup ---
resource "azurerm_recovery_services_vault" "vault" {
  name                = "rsv-${var.prefix}-lab"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  sku                 = "Standard"
  storage_mode_type   = var.vault_storage_mode
  soft_delete_enabled = var.soft_delete_enabled
}

# Daily backup at 22:00 UK time, kept 7 days + 4 weekly + 3 monthly
resource "azurerm_backup_policy_vm" "daily" {
  name                = "policy-daily-7d"
  resource_group_name = azurerm_resource_group.rg.name
  recovery_vault_name = azurerm_recovery_services_vault.vault.name
  timezone            = "GMT Standard Time"

  # Instant restore snapshots kept on the VM's disks for fast restores
  instant_restore_retention_days = 2

  backup {
    frequency = "Daily"
    time      = "22:00"
  }

  retention_daily {
    count = 7
  }

  retention_weekly {
    count    = 4
    weekdays = ["Sunday"]
  }

  retention_monthly {
    count    = 3
    weekdays = ["Sunday"]
    weeks    = ["First"]
  }
}

resource "azurerm_backup_protected_vm" "vm" {
  resource_group_name = azurerm_resource_group.rg.name
  recovery_vault_name = azurerm_recovery_services_vault.vault.name
  source_vm_id        = azurerm_linux_virtual_machine.vm.id
  backup_policy_id    = azurerm_backup_policy_vm.daily.id
}
