packer {
  required_version = ">= 1.7.0"
  required_plugins {
    vsphere = {
      version = ">= 1.4.2"
      source  = "github.com/hashicorp/vsphere"
    }
  }
}

source "vsphere-iso" "example" {
  # vSphere settings
  vcenter_server      = var.vcenter_server
  username            = var.vcenter_username
  password            = var.vcenter_password
  insecure_connection = true
  cluster             = var.vcenter_cluster
  datacenter          = var.vcenter_datacenter
  datastore           = var.vcenter_datastore

  # VM settings
  vm_name              = "packer-template"
  guest_os_type        = "ubuntu64Guest"
  CPUs                 = 2
  RAM                  = 4096
  disk_controller_type = ["pvscsi"]
  network_adapters {
    network = var.vcenter_network
    network_card = "vmxnet3"
  }
  
  storage {
    disk_size = 60000
    disk_thin_provisioned = true
  }

  # ISO settings
  iso_url      = "https://releases.ubuntu.com/24.04.2/ubuntu-24.04.2-live-server-amd64.iso"
  iso_checksum = "sha256:d6dab0c3a657988501b4bd76f1297c053df710e06e0c3aece60dead24f270b4d"

  # Boot and provisioning
  boot_command = [
    "c<wait>",
    "linux /casper/vmlinuz autoinstall ds='nocloud-net;seedfrom=http://{{ .HTTPIP }}:{{ .HTTPPort }}/'",
    "<enter><wait2s>",
    "initrd /casper/initrd",
    "<enter><wait2s>",
    "boot",
    "<wait2s><enter>"
  ]
  http_directory = "http"

  # SSH settings
  ssh_username = "ubuntu"
  ssh_password = "ubuntu"
  ssh_timeout  = "20m"

  # Cleanup
  shutdown_command = "echo 'ubuntu' | sudo -S systemctl poweroff"
  shutdown_timeout = "5m"
}

build {
  sources = [
    "source.vsphere-iso.example"
  ]

  provisioner "shell" {
    execute_command = "echo 'ubuntu' | {{.Vars}} sudo -S -E '{{.Path}}'"
    scripts = [
      "scripts/install_powercli.sh",
      "scripts/install_hashicorp_tools.sh",
      "scripts/install_ansible.sh"
    ]
  }
}
