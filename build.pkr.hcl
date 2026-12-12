packer {
  required_version = ">= 1.14.0"
  required_plugins {
    qemu = {
      source  = "github.com/hashicorp/qemu"
      version = "= 1.1.3"
    }
    ansible = {
      source  = "github.com/hashicorp/ansible"
      version = "= 1.1.3"
    }
  }
}

variable "firmware_dir" {
  type = string
}

source "qemu" "noble" {
  iso_url          = "https://cloud-images.ubuntu.com/releases/noble/release-20261017/ubuntu-24.04-server-cloudimg-arm64.img"
  iso_checksum     = "sha256:50e24e1fb79e89116e939d90aa7738f7af48c442fa1bc2510131e0b39c50348e"
  disk_image       = true
  disk_size        = "8G"
  format           = "qcow2"
  disk_interface   = "virtio"
  disk_discard     = "unmap"
  output_directory = "artifacts"
  vm_name          = "pr13-arm64.qcow2"

  qemu_binary       = "qemu-system-aarch64"
  machine_type      = "virt"
  accelerator       = "hvf"
  cpu_model         = "host"
  cpus              = 2
  memory            = 2048
  headless          = true
  net_device        = "virtio-net-pci"
  efi_firmware_code = "${var.firmware_dir}/edk2-aarch64-code.fd"
  efi_firmware_vars = fileexists("${var.firmware_dir}/edk2-aarch64-vars.fd") ? "${var.firmware_dir}/edk2-aarch64-vars.fd" : "${var.firmware_dir}/edk2-arm-vars.fd"

  cd_label        = "cidata"
  cdrom_interface = "virtio-scsi"
  cd_content = {
    "meta-data" = file("cloud-init/meta-data")
    "user-data" = templatefile("cloud-init/user-data.yaml.tftpl", {
      ssh_public_key = trimspace(file(".local/build_ed25519.pub"))
    })
  }
  ssh_username         = "ubuntu"
  ssh_private_key_file = ".local/build_ed25519"
  ssh_timeout          = "10m"
  qemuargs = [
    ["-netdev", "user,id=user.0,hostfwd=tcp:127.0.0.1:{{ .SSHHostPort }}-:22"]
  ]
  shutdown_command = "sudo poweroff"
  shutdown_timeout = "3m"
}

build {
  sources = ["source.qemu.noble"]

  provisioner "ansible" {
    playbook_file = "image.yml"
    use_proxy     = false
    user          = "ubuntu"
  }
}
