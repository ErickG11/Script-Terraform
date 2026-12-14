# TechUStart: servidor de desarrollo en Azure con Terraform

Crea una VM Linux (Ubuntu Server 24.04 LTS) con Apache instalado automaticamente y acceso web por el puerto 80.

## Recursos

| Recurso | Nombre |
| --- | --- |
| Grupo de recursos | rg-techustart-dev |
| Red virtual / subred | vnet-techustart-dev / snet-web |
| IP publica (Standard, estatica) | pip-techustart-dev |
| Grupo de seguridad de red | nsg-techustart-dev |
| Interfaz de red | nic-techustart-dev |
| Maquina virtual | vm-techustart-dev |

## Variables

| Variable | Tipo | Valor por defecto |
| --- | --- | --- |
| azure_region | string | eastus |
| tamano_vm | string | Standard_B1s |

## Requisitos

- Terraform 1.5 o superior
- Azure CLI
- Una suscripcion de Azure activa
- Una llave SSH RSA en `~/.ssh/id_rsa.pub`

## Uso (macOS o Linux)

```bash
# Solo si no existe la llave SSH
mkdir -p ~/.ssh
[ -f ~/.ssh/id_rsa.pub ] || ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa

az login
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)

terraform init
terraform fmt -check
terraform validate
terraform plan -out tfplan
terraform apply tfplan
```

En Windows (PowerShell) la suscripcion se define con `$env:ARM_SUBSCRIPTION_ID = (az account show --query id -o tsv)`.

Al terminar, Terraform imprime `ip_publica`. Espere de 1 a 3 minutos a que termine la instalacion y abra `http://<ip_publica>`.

Para eliminar todo y evitar costos:

```bash
terraform destroy
```

## Si la region o el tamano no estan disponibles

Algunas suscripciones (por ejemplo, Azure for Students) restringen regiones o el tamano Standard_B1s (errores `SkuNotAvailable`, `NotAvailableForSubscription` o `RequestDisallowedByAzure`). No hace falta cambiar el codigo:

```bash
terraform apply -var="azure_region=eastus2" -var="tamano_vm=Standard_B2ats_v2"
```

## Estabilidad y seguridad

- El proveedor azurerm queda fijado en `~> 4.0`: acepta mejoras 4.x y nunca salta a la 5.0, que tiene cambios incompatibles.
- `.terraform.lock.hcl` guarda la version exacta usada.
- La imagen usa la linea 24.04 LTS; `latest` entrega el ultimo parche dentro de esa version.
- La unica regla de entrada agregada es el puerto 80. El puerto 22 no se abre a internet.
- El acceso SSH es solo por llave publica; no hay contrasenas ni credenciales en el repositorio.
