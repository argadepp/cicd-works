# k8s-provisioner — Azure host infrastructure

This folder provisions an Ubuntu VM in Azure that can run the upstream
[k8s-provisioner](https://k8s-provisioner-docs.pages.dev/) lab using nested
VirtualBox VMs and Vagrant.

Terraform creates only the Azure host VM and its networking. Cloud-init installs
the host prerequisites. The Kubernetes lab itself is created later by the
upstream project's Vagrantfile.

## Architecture and sizing

The upstream lab defines four nested VMs:

| Node | vCPU | RAM |
|---|---:|---:|
| storage | 2 | 3 GiB |
| controlplane | 4 | 6 GiB |
| node01 | 2 | 6 GiB |
| node02 | 2 | 4 GiB |
| **Total guest allocation** | **10** | **19 GiB** |

The upstream documentation calls for at least 20 GB RAM, 9 vCPUs and 70 GB
disk, and recommends 32 GB host RAM. This configuration defaults to
**Standard_D16s_v5 (16 vCPUs, 64 GiB RAM)** with a 128 GB Premium SSD OS disk.
Microsoft lists nested virtualization as supported for the Dsv5 series.

The VM is intentionally large and can be expensive. Start it only when you
plan to use the lab, and run Terraform destroy when you no longer need it.
Actual pricing and regional SKU availability depend on your Azure subscription.

## 1. Workstation prerequisites

- Azure CLI logged in to the correct subscription.
- Terraform >= 1.6.
- An SSH key pair (Ed25519 recommended).

    az login
    az account set --subscription "<SUBSCRIPTION_ID>"

    # Generate a key if you do not already have one.
    ssh-keygen -t ed25519 -C "k8s-provisioner-lab"

Find your public IP and use it as a single-host CIDR (/32). Do not expose SSH
to the whole internet.

## 2. Configure Terraform

    cd k8s-provisioner/terraform
    cp terraform.tfvars.example terraform.tfvars

Edit terraform.tfvars:

- Set allowed_ssh_cidr to your public IP followed by /32.
- Confirm ssh_public_key_path points to your public key.
- Change location or vm_size if the default SKU is unavailable in your region.
- Optionally set subscription_id.

The default VM size is Standard_D16s_v5. It supports nested virtualization
and provides 16 vCPUs / 64 GiB RAM. Check quota and availability in your
subscription before applying.

## 3. Deploy the Azure VM

    terraform init
    terraform fmt -recursive
    terraform validate
    terraform plan -out=tfplan
    terraform apply tfplan

Get the SSH command and address:

    terraform output -raw ssh_command
    terraform output -raw public_ip_address

Connect using the command printed by Terraform:

    ssh azureuser@<PUBLIC_IP>

If you changed admin_username, use that username instead.

## 4. Verify installed prerequisites

Cloud-init installs the tools automatically on first boot. Follow progress:

    sudo tail -f /var/log/cloud-init-output.log
    cloud-init status --wait

Clone this repository on the VM and run its verification script:

    git clone https://github.com/argadepp/cicd-works.git
    cd cicd-works/k8s-provisioner
    bash scripts/verify-prerequisites.sh

Then return to your home directory before cloning the upstream project.

The host prerequisites installed are:

- VirtualBox 7.1 and its DKMS kernel driver.
- Vagrant 2.4+ and the vagrant-triggers plugin used by the upstream Vagrantfile.
- Latest stable Go (the upstream project requires Go 1.27+).
- Latest stable kubectl (the upstream project requires kubectl 1.37+).
- Git, Make, curl, jq, unzip, build tools and kernel headers.

If the VirtualBox kernel driver did not load, reboot the Azure VM and check:

    sudo modprobe vboxdrv
    lsmod | grep vbox

## 5. Build and start the upstream lab

After the host prerequisites are verified:

    git clone https://github.com/gilmararaujo/k8s-provisioner.git
    cd k8s-provisioner

    make deps
    make build-linux-amd64

    cd vagrant
    vagrant up

The first run downloads the Debian 13 Vagrant box and provisions the four
nested VMs. It can take a while. The upstream lab uses a VirtualBox host-only
network (192.168.56.0/24); the nested VM IPs are internal to the Azure VM and
are not directly reachable from the public internet.

When provisioning finishes, follow the upstream documentation for kubeconfig,
DNS and CA trust setup:

- [Official quick start](https://k8s-provisioner-docs.pages.dev/docs/getting-started/quick-start/)
- [Official project repository](https://github.com/gilmararaujo/k8s-provisioner)

## Security notes

- Only TCP/22 is allowed inbound, and only from allowed_ssh_cidr.
- Kubernetes API, Grafana, Vault and other lab services are not exposed on
  public IP ports. Use SSH tunnels when remote UI access is needed.
- SSH password authentication is disabled; Terraform injects your public key.
- Do not commit terraform.tfvars, Terraform state, private keys or generated
  lab credentials.
- This is a learning lab, not a production deployment.

## Cleanup

From the Terraform directory:

    terraform destroy

This deletes the Azure resource group and all resources managed by this
configuration. Back up anything you want to keep before destroying it.
