# Values Terraform prints in the terminal after a successful apply

output "resource_group_name" {
  description = "Name of the resource group"
  value       = azurerm_resource_group.rg.name
}

output "vnet_id" {
  description = "ID of the virtual network"
  value       = azurerm_virtual_network.vnet.id
}

output "subnet_address_prefix" {
  description = "Address range of the backend subnet"
  value       = azurerm_subnet.subnet.address_prefixes[0]
}

output "nsg_name" {
  description = "Name of the network security group"
  value       = azurerm_network_security_group.nsg.name
}
