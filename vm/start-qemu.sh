#!/usr/bin/env bash
set -euo pipefail

if (( $# != 4 )); then
  echo "Usage: bash vm/start-qemu.sh ubuntu-cloud.qcow2 ssh-key.pub HOST_BIND_IP VM_WORK_DIR" >&2
  exit 2
fi

base_image=$(realpath "$1")
public_key=$(<"$2")
bind_ip=$3
work_dir=$4
cloud_config="$(dirname "$0")/cloud-init.yml"
mkdir -p "$work_dir"

if [[ ! -f "$work_dir/system.qcow2" ]]; then
  qemu-img create -f qcow2 -F qcow2 -b "$base_image" "$work_dir/system.qcow2" 12G
fi

{
  cat "$cloud_config"
  printf '\nssh_pwauth: false\nssh_authorized_keys:\n  - %s\n' "$public_key"
} > "$work_dir/user-data"
printf 'instance-id: ssed-taskflow\nlocal-hostname: ssed-taskflow\n' > "$work_dir/meta-data"
cloud-localds "$work_dir/seed.iso" "$work_dir/user-data" "$work_dir/meta-data"

qemu-system-x86_64 \
  -name ssed-taskflow -accel kvm -cpu host -smp 2 -m 1536 \
  -drive "file=$work_dir/system.qcow2,format=qcow2,if=virtio" \
  -drive "file=$work_dir/seed.iso,format=raw,media=cdrom,readonly=on" \
  -nic "user,model=virtio-net-pci,hostfwd=tcp:$bind_ip:22-:22,hostfwd=tcp:$bind_ip:80-:80" \
  -display none -serial "file:$work_dir/serial.log" -daemonize -pidfile "$work_dir/vm.pid"

printf 'Ubuntu guest SSH and HTTP are forwarded on %s.\n' "$bind_ip"
