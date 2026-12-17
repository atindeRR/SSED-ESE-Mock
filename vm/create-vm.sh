#!/usr/bin/env bash
# Lab 2 - Create the Ubuntu VM on VirtualBox from the official Ubuntu 24.04 cloud image.
# Run from Git Bash on Windows. Requires VirtualBox 7.x and the seed ISO
# (built from vm/cloud-init/* with genisoimage, volume label "cidata").
#
#   VM_NAME=ssed-lab2-vm
#   NIC1 = NAT (internet access)      MAC 08:00:27:aa:bb:01 -> eth0, DHCP
#   NIC2 = Host-Only 192.168.56.0/24   MAC 08:00:27:aa:bb:02 -> eth1, 192.168.56.150
set -euo pipefail

VBM="${VBM:-/c/Program Files/Oracle/VirtualBox/VBoxManage.exe}"
ASSETS="${ASSETS:-/d/MOCKSSED/vm-assets}"
VM_NAME="${VM_NAME:-ssed-lab2-vm}"
OVA="${ASSETS}/noble.ova"
SEED_ISO="${ASSETS}/seed.iso"

[[ -f "$OVA" ]] || { echo "Missing $OVA"; exit 1; }
[[ -f "$SEED_ISO" ]] || { echo "Missing $SEED_ISO"; exit 1; }

if "$VBM" showvminfo "$VM_NAME" >/dev/null 2>&1; then
  echo "VM $VM_NAME already exists"
else
  # Keep the VM and its disk on D: (large storage drive), not on C:
  mkdir -p /d/MOCKSSED/vms
  "$VBM" import "$OVA" --vsys 0 --vmname "$VM_NAME" --basefolder 'D:\MOCKSSED\vms' --cpus 2 --memory 2048
  # Resize the disk to 20 GB so Docker images and containers fit
  DISK=$("$VBM" showvminfo "$VM_NAME" --machinereadable | sed -n 's/^SCSI-0-0="\(.*\)"$/\1/p')
  [[ -n "$DISK" ]] && "$VBM" modifymedium disk "$DISK" --resize 20480 || true
fi

# Networking: NIC1 NAT, NIC2 Host-Only with fixed MACs matching cloud-init network-config
"$VBM" modifyvm "$VM_NAME" --nic1 nat --macaddress1 080027AABB01 \
  --nic2 hostonly --hostonlyadapter2 "VirtualBox Host-Only Ethernet Adapter" --macaddress2 080027AABB02 \
  --memory 2048 --cpus 2 --audio none --usb off

# Attach the cloud-init NoCloud seed ISO as a DVD drive
if ! "$VBM" showvminfo "$VM_NAME" --machinereadable | grep -q 'seed.iso'; then
  "$VBM" storagectl "$VM_NAME" --name CloudInit --add ide --controller PIIX4 >/dev/null 2>&1 || true
  "$VBM" storageattach "$VM_NAME" --storagectl CloudInit --port 0 --device 0 --type dvddrive --medium "$SEED_ISO"
fi

"$VBM" startvm "$VM_NAME" --type headless
echo "VM $VM_NAME started"
