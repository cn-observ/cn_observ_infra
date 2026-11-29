# Infra

k3s cluster IaC on OpenStack.

## Requirements

- Linux, macOS or WSL2
- Terraform >= 1.6, Ansible core >= 2.16
- SSH key `~/.ssh/id_ed25519`, its public key listed in `terraform/terraform.tfvars`
- OpenStack application credential in `~/.config/openstack/clouds.yaml`

## Initial Setup

For this demo Terraform runs on and is managed from one host. Run all commands from the repository root.

Terraform uses the cloud `engines` from `clouds.yaml`. For another cloud set `cloud` in `terraform/terraform.tfvars`.

Reserve the public IP of the bastion once.

```bash
openstack --os-cloud engines floating ip create --description cn-observ-bastion public
```

Set up and fill in `terraform/terraform.tfvars`

```bash
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
```

Initialize Terraform once and create the VMs:

```bash
terraform -chdir=terraform init
terraform -chdir=terraform apply
```

Install k3s, Argo CD and kubectl on the bastion.

```bash
ansible-playbook ansible/site.yml
```

## Commands

Check that Ansible reaches all VMs:

```bash
ansible all -m ansible.builtin.ping
```

Preview configuration changes without applying them:

```bash
ansible-playbook ansible/site.yml --check --diff
```

Log in to the bastion:

```bash
ssh debian@86.119.31.129
```

Use the cluster on the bastion:

```bash
kubectl get nodes
```

Log in to cn-observ-cp:

```bash
ssh -J debian@86.119.31.129 debian@10.10.0.11
```

Log in to cn-observ-worker:

```bash
ssh -J debian@86.119.31.129 debian@10.10.0.12
```

Open the Argo CD UI at https://localhost:8443 through a tunnel over the bastion:

```bash
ssh -N -L 8443:10.10.0.12:30443 debian@86.119.31.129
```

A rebuilt VM has a new host key, but all IPs stay the same. Remove the old keys after every rebuild, otherwise SSH and Ansible refuse the VMs:

```bash
ssh-keygen -R 86.119.31.129
ssh-keygen -R 10.10.0.11
ssh-keygen -R 10.10.0.12
```