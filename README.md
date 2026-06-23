# Infrastructure Initialization

[![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fgist.githubusercontent.com%2Fmatejskubic%2F937061eb3e332a5694f564c3ddb92c85%2Fraw%2Fa0c7c62d02ed93bbeadfd2ac0250e687a3fc8a5e%2Ftemplate.json)

## Intention

This folder initializes the minimum Azure foundation needed for DevOps-driven infrastructure deployments.

## What It Does

The initialization flow creates a dedicated identity resource group, provisions a user-assigned managed identity, optionally attaches workload federation, creates the target managed resource group, and grants delegated permission for controlled role assignment automation in that target scope.

## Design

The main template orchestrates the setup and delegates permission assignment logic to a focused module.

## Security Model

Delegation is intentionally constrained so the automation identity cannot assign or remove highly privileged RBAC roles, and all operational permissions stay scoped to the target managed resource group.

