# 1. Configuracion de Terraform y bloqueo de versiones
terraform {
  required_version = ">= 1.5.0, < 2.0.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

# 2. Proveedor de Azure
# La suscripcion se toma de la variable de entorno ARM_SUBSCRIPTION_ID
provider "azurerm" {
  features {}
}

# 3. Grupo de recursos
resource "azurerm_resource_group" "rg" {
  name     = "rg-techustart-dev"
  location = var.azure_region
}

# 4. Red basica: red virtual, subred e IP publica
resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-techustart-dev"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}

resource "azurerm_subnet" "subnet" {
  name                 = "snet-web"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

resource "azurerm_public_ip" "pip" {
  name                = "pip-techustart-dev"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# 5. Grupo de seguridad de red: solo se abre el puerto 80 (HTTP)
resource "azurerm_network_security_group" "nsg" {
  name                = "nsg-techustart-dev"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  security_rule {
    name                       = "permitir-http"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "subnet_nsg" {
  subnet_id                 = azurerm_subnet.subnet.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}

# 6. Interfaz de red: une la VM con la subred y la IP publica
resource "azurerm_network_interface" "nic" {
  name                = "nic-techustart-dev"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "ipconfig-principal"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.pip.id
  }
}

# Script que se ejecuta en el primer arranque de la VM
locals {
  script_apache = <<-EOT
    #!/bin/bash
    export DEBIAN_FRONTEND=noninteractive
    sudo apt update && sudo apt install apache2 -y
    sudo systemctl enable --now apache2
  EOT
}

# 7. Maquina virtual Linux (Ubuntu Server 24.04 LTS)
resource "azurerm_linux_virtual_machine" "vm" {
  name                  = "vm-techustart-dev"
  location              = azurerm_resource_group.rg.location
  resource_group_name   = azurerm_resource_group.rg.name
  size                  = var.tamano_vm
  admin_username        = "azureuser"
  network_interface_ids = [azurerm_network_interface.nic.id]

  # Acceso SSH solo con llave publica (sin contrasena)
  disable_password_authentication = true

  admin_ssh_key {
    username   = "azureuser"
    public_key = file(pathexpand("~/.ssh/id_rsa.pub"))
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  # Automatizacion: script Bash en Base64 (se normalizan saltos de linea de Windows)
  custom_data = base64encode(replace(local.script_apache, "\r\n", "\n"))

  depends_on = [azurerm_subnet_network_security_group_association.subnet_nsg]
}

# 8. Salida: IP publica de la VM
output "ip_publica" {
  description = "Direccion IP publica de la maquina virtual"
  value       = azurerm_public_ip.pip.ip_address
}
