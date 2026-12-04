#!/usr/bin/env bash
set -Eeuo pipefail

failures=0
check() {
  local name="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    printf 'PASS  %s\n' "$name"
  else
    printf 'FAIL  %s\n' "$name"
    failures=$((failures + 1))
  fi
}

check "git" git --version
check "make" make --version
check "Go >= 1.27" bash -c 'v="$(go version | awk "{print \$3}" | sed "s/^go//")"; [[ "$(printf "%s\\n%s\\n" 1.27 "$v" | sort -V | head -n1)" == 1.27 ]]'
check "kubectl >= 1.37" bash -c 'v="$(kubectl version --client -o json | jq -r .clientVersion.gitVersion | sed "s/^v//")"; [[ "$(printf "%s\n%s\n" 1.37 "$v" | sort -V | head -n1)" == 1.37 ]]'
check "Vagrant >= 2.4" bash -c 'v="$(vagrant --version | awk "{print \$2}")"; [[ "$(printf "%s\n%s\n" 2.4 "$v" | sort -V | head -n1)" == 2.4 ]]'
check "VirtualBox 7" bash -c 'VBoxManage --version | grep -Eq "^7\."'
check "VirtualBox kernel driver" test -e /dev/vboxdrv
check "Vagrant triggers plugin" bash -c 'vagrant plugin list | grep -q vagrant-triggers'

if (( failures > 0 )); then
  echo "$failures prerequisite check(s) failed."
  exit 1
fi

echo "All prerequisites are installed."
