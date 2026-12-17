#!/usr/bin/env bash
set -euo pipefail
cd /tmp
ssh-keygen -q -t ed25519 -N '' -f taskflow-key
cat > user-data <<EOF
#cloud-config
ssh_authorized_keys:
  - $(cat taskflow-key.pub)
runcmd:
  - apt-get -o Acquire::Retries=4 update
  - apt-get -o Acquire::Retries=4 install -y --no-install-recommends docker.io docker-compose-v2 ufw
  - usermod -aG docker ubuntu
  - ufw allow OpenSSH
  - ufw allow 80/tcp
  - ufw --force enable
  - systemctl enable --now docker
EOF
cat > network <<'EOF'
version: 2
ethernets:
  nat:
    match: {macaddress: "52:54:00:11:22:01"}
    dhcp4: true
  lab:
    match: {macaddress: "52:54:00:11:22:02"}
    addresses: [192.168.56.42/24]
EOF
cloud-localds --network-config=network seed.iso user-data
base=https://cloud-images.ubuntu.com/noble/current
img=noble-server-cloudimg-amd64.img
curl -fsSL --retry 4 "$base/$img" -o "$img"
curl -fsSL --retry 4 "$base/SHA256SUMS" | grep -F "*$img" | sha256sum -c -
qemu-img resize "$img" 12G
sudo ip tuntap add dev labtap mode tap user "$USER"
sudo ip addr add 192.168.56.1/24 dev labtap
sudo ip link set labtap up
sudo setfacl -m "u:$USER:rw" /dev/kvm
qemu-system-x86_64 -enable-kvm -cpu host -smp 2 -m 2048 -display none -daemonize \
  -serial file:/tmp/guest.log -drive "file=$img,if=virtio,format=qcow2" \
  -drive file=seed.iso,format=raw,if=virtio,readonly=on \
  -nic user,model=virtio-net-pci,mac=52:54:00:11:22:01 \
  -nic tap,ifname=labtap,script=no,downscript=no,model=virtio-net-pci,mac=52:54:00:11:22:02
