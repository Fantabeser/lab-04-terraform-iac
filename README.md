# 🏗️ Infrastructure as Code with Terraform on Azure

**Terraform · Azure CLI · Azure Resource Manager · Virtual Network · Network Security Groups**

### 🎥 Watch me build this lab!
👉 [Watch the video walkthrough on Loom](https://www.loom.com/share/8a6e5129f2a244dcbdbec75a3ab65b73)

| | |
|---|---|
| **Cloud** | Microsoft Azure |
| **Tooling** | Terraform (azurerm provider `5.0.0`), Azure CLI, Antigravity code editor |
| **Resources** | Resource Group, Virtual Network, Subnet, Network Security Group |
| **Author** | Fanta Amouzougan |

---

## Overview

I described an Azure network in a set of Terraform configuration files and let Terraform build it. Instead of clicking through the portal, I wrote down **what** I wanted and Terraform worked out **how** to build it, in the right order.

The full lifecycle ran from code:

| Stage | Command | Result |
|---|---|---|
| Build | `terraform apply` | Resource group, virtual network, and subnet created |
| Change | `terraform apply` again | Network security group added, nothing else touched |
| Tear down | `terraform destroy` | All four resources removed in one command |

The environment is now a file that can be versioned, reviewed, reused, and thrown away, instead of a series of portal clicks nobody can audit.

**Skills demonstrated**

- Writing declarative infrastructure in HCL (HashiCorp Configuration Language)
- Organizing configuration into separate files for the provider, variables, resources, and outputs
- Keeping secrets such as the subscription ID out of source control
- Running the Terraform workflow: `init`, `plan`, `apply`, `destroy`
- Using resource references so Terraform resolves build order on its own
- Changing a live environment safely by reviewing the plan first
- Understanding Terraform state and why it must stay in sync with Azure

---

## 🗺️ Architecture

![Architecture diagram](architecture.svg)

**How to read it:** the `.tf` files are the **desired state**. Azure is the **actual state**. `terraform.tfstate` is Terraform's memory that links the two.

1. **init** downloads the `azurerm` provider, the plugin that knows how to talk to Azure.
2. **plan** compares the configuration against the state file and shows exactly what would change. It changes nothing.
3. **apply** calls the Azure Resource Manager API to build the difference, then records the result in the state file.

---

## Prerequisites

- Active Azure subscription
- [Terraform](https://developer.hashicorp.com/terraform/install) installed (check with `terraform -version`)
- [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) installed (check with `az version`)
- A code editor with a built-in terminal (I used Antigravity; VS Code works the same way)

---

## Resource Configuration

| Resource | Name | Configuration |
|---|---|---|
| Resource group | `rg-lab04-tf-[yourname]` | East US |
| Virtual network | `vnet-terraform` | `10.0.0.0/16` |
| Subnet | `snet-backend` | `10.0.1.0/24` |
| Network security group | `nsg-web` | Added in a second apply |
| Provider | `hashicorp/azurerm` | Pinned to exactly `5.0.0` (`version = "=5.0.0"`) |

The configuration is split across files, each with one job:

| File | Purpose | Committed to GitHub |
|---|---|---|
| `provider.tf` | Terraform and azurerm provider settings | Yes |
| `variables.tf` | Input variable definitions | Yes |
| `main.tf` | The resource group, virtual network, subnet, and NSG | Yes |
| `outputs.tf` | Values printed after `apply` | Yes |
| `terraform.tfvars` | Variable values, including the Azure subscription ID | **No**, excluded by `.gitignore` |

---

## 🚀 Build Steps

### 1. Sign in to Azure and set up the project

Signed in with the Azure CLI. Terraform uses this session to authenticate, so no password or key goes in the code:

```bash
az login
az account show     # confirms which subscription Terraform will deploy into
```

Created a project folder and opened it in the code editor:

```bash
mkdir terraform-lab
cd terraform-lab
```

### 2. Write the configuration

Created the configuration files in the editor:

- `provider.tf` for the Terraform and azurerm provider settings. The provider reads the subscription ID from a variable (`subscription_id = var.subscription_id`), which azurerm 4.0 and later require.
- `variables.tf` for the input variables
- `main.tf` for the resource group, virtual network, and subnet
- `outputs.tf` for the values to print after deployment
- `terraform.tfvars` for the variable values, including the **Azure subscription ID**. This file stays on my machine and is never committed.

Saved every file before running any command, because **Terraform only reads what is saved to disk**.

The virtual network and subnet **reference** the resource group (`azurerm_resource_group.rg.name`). Those references are how Terraform learns the build order, so the order of blocks in the file does not matter.

### 3. Deploy

```bash
terraform init      # downloads the azurerm provider and writes .terraform.lock.hcl
terraform plan      # read-only preview
terraform apply     # type the full word "yes" to confirm
```

| Command | Expected output |
|---|---|
| `terraform init` | `Terraform has been successfully initialized!` |
| `terraform plan` | `Plan: 3 to add, 0 to change, 0 to destroy.` |
| `terraform apply` | `Apply complete! Resources: 3 added, 0 changed, 0 destroyed.` |

Terraform created the resource group first, then the virtual network, then the subnet, following the dependencies in the code.

### 4. Verify in the portal

Resource groups → `rg-lab04-tf-[yourname]` → `vnet-terraform` → **Subnets** shows `snet-backend` at `10.0.1.0/24`. A subnet lives inside its virtual network, so it is not listed as a separate resource in the group, but Terraform tracks it as its own resource in state.

### 5. Test configuration drift

Added a tag (`owner: fanta`) to the resource group **directly in the portal**, outside of Terraform, then:

```bash
terraform plan      # Plan: 0 to add, 1 to change, 0 to destroy.
terraform apply     # removes the tag
```

Terraform treats the configuration files as the source of truth. It caught the manual change and removed the tag so Azure matched the code again. This mismatch is called **configuration drift**, and it is why resources managed by Terraform are changed only through code.

### 6. Change the live environment

Added the network security group block to the bottom of `main.tf` without touching anything else, then:

```bash
terraform plan      # Plan: 1 to add, 0 to change, 0 to destroy.
terraform apply     # Apply complete! Resources: 1 added.
```

**This is the key idea of Infrastructure as Code.** Terraform compared the updated file to its state, saw that the resource group, virtual network, and subnet already matched, and added only the NSG. I describe the end result, and Terraform works out the steps.

### 7. Destroy

```bash
terraform destroy   # Plan: 0 to add, 0 to change, 4 to destroy.
```

Typed `yes`. Terraform removed all four resources in dependency order, ending with the resource group: `Destroy complete! Resources: 4 destroyed.`

Resources are destroyed through Terraform, not the portal. Deleting in the portal leaves the state file believing resources still exist, which breaks the next plan.

---

## Troubleshooting

| Issue | Resolution |
|---|---|
| `Resource group already exists` | A group with that name is already in the subscription. Use a unique name or delete the old group. |
| `terraform: command not found` | Terraform is not installed or not on the PATH. Install it, reopen the terminal, and check with `terraform -version`. |
| Authentication or subscription errors | Run `az login` again, then `az account show` to confirm the right subscription is active. |
| `Syntax error on line X` | Usually a missing `}` or `"`. Every `{` needs a matching `}`. |
| `apply` says "No changes" but nothing exists in Azure | A file was not saved before running the command. Save every `.tf` file and run `terraform plan` again. |
| Plan shows `0 to add` on a fresh start | The state file already tracks the resources. Run `terraform destroy` first to start over. |
| `apply` fails partway through | A temporary Azure API error. Run `terraform apply` again: it skips what exists and retries what failed. |

---

## 🛡️ Production Hardening

| Area | This lab | Production |
|---|---|---|
| State storage | Local `terraform.tfstate` on my machine | **Remote state** in an Azure Storage account with state locking, so a team shares one source of truth |
| State and secrets in Git | `terraform.tfstate`, `.terraform/`, and `terraform.tfvars` excluded by `.gitignore` | Never committed: state and variable files can contain sensitive values. `.terraform.lock.hcl` *is* committed to pin provider versions. |
| Subscription ID | In a local `terraform.tfvars` file | Supplied by environment variables or the pipeline, never stored in files |
| Network security group | Empty and not associated with the subnet | Associated with the subnet and given explicit inbound and outbound rules |
| Authentication | My own signed-in Azure session | A **service principal with OIDC** or a **managed identity** for pipelines |
| Deployment | Commands run by hand | A **CI/CD pipeline** that runs `plan` on every pull request and `apply` after approval |
| Provider version | Pinned to exactly `5.0.0` | A range such as `~> 5.0` to pick up patch fixes, with major upgrades tested first |

---

## Key Concepts

| Concept | Meaning |
|---|---|
| **Infrastructure as Code (IaC)** | Managing infrastructure through code files instead of manual portal clicks |
| **Declarative** | Describing the end result you want and letting the tool work out the steps |
| **Provider** | The plugin that lets Terraform talk to a platform, here `azurerm` for Azure |
| **State file** | Terraform's record of everything it created, used to calculate the next change |
| **Plan** | A read-only preview of what Terraform will add, change, or destroy |
| **Dependency** | A reference from one resource to another that sets the build and destroy order |
| **Configuration drift** | When real infrastructure no longer matches the code because it was changed elsewhere |
| **Idempotent** | Running `apply` again with no code changes produces no changes |

---

## Cleanup

```bash
terraform destroy
```

Type `yes`, then confirm in the portal that `rg-lab04-tf-[yourname]` no longer appears under **Resource groups**. If it does, wait 30 seconds and refresh.

---

## 👩🏾‍💻 Author

**Fanta Amouzougan**

- GitHub: [github.com/Fantabeser](https://github.com/Fantabeser)
- LinkedIn: [linkedin.com/in/fanta-amouzougan-bb5b78252](https://www.linkedin.com/in/fanta-amouzougan-bb5b78252)

---

## References

- [What is Infrastructure as Code with Terraform?](https://developer.hashicorp.com/terraform/tutorials/azure-get-started/infrastructure-as-code)
- [Terraform azurerm provider documentation](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Terraform on Azure (Microsoft Learn)](https://learn.microsoft.com/azure/developer/terraform/overview)
- [Store Terraform state in Azure Storage](https://learn.microsoft.com/azure/developer/terraform/store-state-in-azure-storage)
- [Authenticate Terraform to Azure with the Azure CLI](https://learn.microsoft.com/azure/developer/terraform/authenticate-to-azure-with-azure-cli)
