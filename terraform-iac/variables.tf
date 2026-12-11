variable "environment" {
  description = "Ambiente do laboratorio: dev, qa ou prd."
  type        = string

  validation {
    condition     = contains(["dev", "qa", "prd"], var.environment)
    error_message = "environment deve ser dev, qa ou prd."
  }
}

variable "location" {
  description = "Regiao Azure declarada no tfvars de cada ambiente."
  type        = string

  validation {
    condition     = length(trimspace(var.location)) > 0
    error_message = "location deve informar uma regiao Azure."
  }
}

variable "node_vm_size" {
  description = "SKU da VM do unico no AKS; disponibilidade e quota dependem da assinatura e regiao."
  type        = string

  validation {
    condition     = can(regex("^Standard_[A-Za-z0-9_]+$", var.node_vm_size))
    error_message = "node_vm_size deve ser uma SKU Azure no formato Standard_*."
  }
}

variable "acr_suffix" {
  description = "Sufixo estavel fornecido externamente (TF_VAR_acr_suffix) para o nome global do ACR."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{6,12}$", var.acr_suffix))
    error_message = "acr_suffix deve conter de 6 a 12 letras minusculas ou numeros; escolha um valor globalmente unico."
  }
}
