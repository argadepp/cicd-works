#!/usr/bin/env bash
set -Eeuo pipefail

# Run by cloud-init as root. Safe to rerun.
export DEBIAN_FRONTEND=noninteractive
ADMIN_USERNAME="${ADMIN_USERNAME:-azureuser}"

echo "==> Installing host packages"
apt-get update
apt-get install -y --no-install-recommends \
  build-essential dkms ca-certificates curl git jq make net-tools openssl \
  software-properties-common unzip wget gnupg

# Azure Ubuntu images can use a kernel-specific Azure header package. Try the
# running kernel headers first, then the Ubuntu Azure meta-package.
if ! apt-get install -y "linux-headers-$(uname -r)"; then
  apt-get install -y linux-headers-azure
fi

CODENAME="$(. /etc/os-release && echo "$VERSION_CODENAME")"
ARCH="$(dpkg --print-architecture)"

echo "==> Configuring Oracle VirtualBox repository"
install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://www.virtualbox.org/download/oracle_vbox_2016.asc \
  | gpg --dearmor --yes -o /etc/apt/keyrings/oracle-virtualbox.gpg
chmod a+r /etc/apt/keyrings/oracle-virtualbox.gpg
echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/oracle-virtualbox.gpg] https://download.virtualbox.org/virtualbox/debian $CODENAME contrib" \
  > /etc/apt/sources.list.d/virtualbox.list

echo "==> Configuring HashiCorp repository"
curl -fsSL https://apt.releases.hashicorp.com/gpg \
  | gpg --dearmor --yes -o /etc/apt/keyrings/hashicorp-archive-keyring.gpg
chmod a+r /etc/apt/keyrings/hashicorp-archive-keyring.gpg
echo "deb [arch=$ARCH signed-by=/etc/apt/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $CODENAME main" \
  > /etc/apt/sources.list.d/hashicorp.list

apt-get update
apt-get install -y virtualbox-7.1 vagrant

echo "==> Installing latest stable Go (upstream requires Go 1.27+)"
GO_JSON="$(curl -fsSL 'https://go.dev/dl/?mode=json')"
GO_VERSION="$(printf '%s' "$GO_JSON" | jq -r '[.[] | select(.stable == true)][0].version')"
GO_ARCHIVE="$(printf '%s' "$GO_JSON" | jq -r --arg version "$GO_VERSION" '.[] | select(.version == $version) | .files[] | select(.os == "linux" and .arch == "amd64" and .kind == "archive") | .filename' | head -n1)"
test -n "$GO_ARCHIVE"
curl -fsSL "https://go.dev/dl/$GO_ARCHIVE" -o /tmp/go.tar.gz
rm -rf /usr/local/go
tar -C /usr/local -xzf /tmp/go.tar.gz
rm -f /tmp/go.tar.gz
ln -sf /usr/local/go/bin/go /usr/local/bin/go
ln -sf /usr/local/go/bin/gofmt /usr/local/bin/gofmt

echo "==> Installing latest stable kubectl (upstream requires 1.37+)"
KUBECTL_VERSION="$(curl -fsSL https://dl.k8s.io/release/stable.txt)"
curl -fsSLo /usr/local/bin/kubectl "https://dl.k8s.io/release/$KUBECTL_VERSION/bin/linux/amd64/kubectl"
chmod 0755 /usr/local/bin/kubectl

echo "==> Loading VirtualBox kernel driver"
if ! modprobe vboxdrv; then
  echo "WARNING: vboxdrv did not load. A reboot may be required after DKMS finishes." >&2
fi

if id "$ADMIN_USERNAME" >/dev/null 2>&1 && getent group vboxusers >/dev/null; then
  usermod -aG vboxusers "$ADMIN_USERNAME"
  USER_HOME="$(getent passwd "$ADMIN_USERNAME" | cut -d: -f6)"
  install -d -o "$ADMIN_USERNAME" -g "$ADMIN_USERNAME" "$USER_HOME/.vagrant.d"
  echo "==> Installing Vagrant triggers plugin for $ADMIN_USERNAME"
  sudo -H -u "$ADMIN_USERNAME" vagrant plugin install vagrant-triggers
fi

cat > /etc/profile.d/k8s-provisioner-tools.sh <<'PROFILE'
export PATH="/usr/local/go/bin:$PATH"
PROFILE
chmod 0644 /etc/profile.d/k8s-provisioner-tools.sh

echo "==> Prerequisite installation completed"
go version
kubectl version --client
vagrant --version
VBoxManage --version
