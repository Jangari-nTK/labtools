# Packer for VMware vSphere Ubuntu 24.04 Dev-Tools Template

This project uses Packer to build a VMware vSphere template for Ubuntu 24.04.2. The resulting template is pre-configured with a suite of development and administration tools.

## Overview

The Packer build performs the following steps:
1.  Boots an Ubuntu 24.04.2 Server ISO in a new vSphere VM.
2.  Uses `autoinstall` with cloud-init for an unattended installation of the base OS.
3.  Installs `open-vm-tools` for better integration with VMware.
4.  Executes provisioning scripts to install additional software.
5.  Powers off the VM and converts it into a template.

## Installed Software

The following software is installed on the template:
- **Ansible**: Automation engine for configuration management, application deployment, etc.
- **Packer**: For creating identical machine images for multiple platforms from a single source configuration.
- **Terraform**: For building, changing, and versioning infrastructure safely and efficiently.
- **PowerShell**: A cross-platform task automation solution.
- **VCF.PowerCLI**: A PowerShell module for managing VMware Cloud Foundation.

## Prerequisites

- A VMware vSphere environment.
- A network with a DHCP server.

## How to Use

1.  **Clone the repository:**
    ```bash
    git clone https://github.com/Jangari-nTK/packer-vmware-devtools.git
    cd packer-vmware-devtools
    ```

2.  **Configure vSphere Variables:**
    Create a `variables.pkrvars.json` file (or export environment variables) with your vSphere details.
    ```json
    {
      "vcenter_server": "your-vcenter-server",
      "vcenter_username": "your-username",
      "vcenter_password": "your-password",
      "vcenter_cluster": "your-cluster",
      "vcenter_datacenter": "your-datacenter",
      "vcenter_datastore": "your-datastore",
      "vcenter_network": "your-network"
    }
    ```

3.  **Initialize Packer:**
    ```bash
    packer init .
    ```

4.  **Build the Template:**
    ```bash
    packer build -var-file="variables.pkrvars.json" .
    ```

## Configuration Files

- `packer.pkr.hcl`: The main Packer template file.
- `variables.pkr.hcl`: Defines the variables required for the build.
- `http/user-data`: Cloud-init configuration for Ubuntu's `autoinstall`.
- `scripts/`: Contains the provisioning scripts for installing software.
  - `install_ansible.sh`
  - `install_hashicorp_tools.sh`
  - `install_powercli.sh`
