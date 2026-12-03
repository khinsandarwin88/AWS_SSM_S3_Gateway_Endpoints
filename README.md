# AWS SSM Session Manager + S3 Gateway Endpoint Demo

## Overview

This project shows how to connect to private EC2 instances using **AWS Systems Manager (SSM) Session Manager** without SSH keys, bastion hosts, public IPs, or NAT Gateways. Everything is provisioned with **Terraform** in `eu-west-1` (`t3.micro`), paired with a custom **Packer-built Ubuntu 24.04 AMI** (`no-ssm-agent`) that installs the SSM Agent via user data over an **S3 Gateway Endpoint**.

## Architecture

* **Interface VPC Endpoints (`ssm`, `ssmmessages`, `ec2messages`)** create ENIs in the private subnets and send SSM control/session traffic privately over **AWS PrivateLink**.

* **S3 Gateway Endpoint (`com.amazonaws.eu-west-1.s3`)** adds a prefix-list route to the private route tables so EC2 instances can pull `.deb` packages from S3 over the AWS backbone without NAT or internet access.

* **Session & Bootstrap Flow:**

  1. Local operator starts a session via AWS CLI + Session Manager Plugin over TLS/WebSocket.

  2. EC2 instances communicate with SSM / SSM Messages / EC2 Messages Interface Endpoints in the VPC over TCP `443`.

  3. Instance 1 (`no-ssm-agent` custom AMI) runs user data (`wget amazon-ssm-agent.deb`), routing S3 traffic through the private route table and S3 Gateway Endpoint to Amazon S3 in `eu-west-1` with no Internet Gateway or NAT Gateway.

## What I Did

1. **Built a Custom No-SSM-Agent AMI in `eu-west-1`**

   * Ran Packer (`amazon-ebs`) with Ubuntu 24.04 (`t3.micro`) to remove `amazon-ssm-agent` via `snap` and build a custom AMI (`ami-07cd8c7778a281072`) in `eu-west-1`.

2. **Set Up Terraform Runtime & Region Config**

   * Pinned Terraform `1.16.5` locally with `asdf set terraform 1.16.5` and set `eu-west-1` + `t3.micro` in `variables.tf`.

   * Updated `fe-private-instances.tf` so `fe_private_instance1_ami` queries my own AMI (`owners = ["self"]`) and `user_data` pulls `amazon-ssm-agent.deb` from the `eu-west-1` S3 bucket.

3. **Provisioned VPC, IAM & VPC Endpoints**

   * Created VPC `10.0.0.0/16`, three private subnets (`10.0.253.0/24`, `10.0.254.0/24`, `10.0.255.0/24`), and private route tables with no IGW or NAT Gateway.

   * Attached `AmazonSSMManagedInstanceCore` to the EC2 role/profile, configured security groups for TCP `443`, and deployed the S3 Gateway Endpoint plus `ssm`, `ssmmessages`, and `ec2messages` Interface Endpoints (`private_dns_enabled = true`).

4. **Tested Session Manager & Agent Status**

   * Connected to the private custom-AMI instance (`i-052c6dc7f3e099037`, IP `10.0.253.152`) via `aws ssm start-session`.

   * Checked `ip addr`, verified `amazon-ssm-agent.service` was `active (running)`, and read `/var/log/user-data.log` to confirm the S3 download and install completed.

## What I Learned

* **Interface vs. Gateway Endpoints:** Interface endpoints create ENIs in your subnets and use PrivateLink + security groups, while Gateway Endpoints update route tables via AWS prefix lists without ENIs or interface hourly fees.

* **All Three SSM Endpoints Matter:** `ssm`, `ssmmessages`, and `ec2messages` are all needed for Session Manager registration and interactive shell sessions.

* **Fetching Packages Without Internet Access:** Even when external internet/`apt-get` is blocked, an S3 Gateway Endpoint lets user data download regional AWS packages directly from S3.

* **Region & AMI Filters:** AMI IDs, `owners = ["self"]`, and regional S3 URLs (`s3.<region>.amazonaws.com/...`) have to match `eu-west-1` so `terraform plan` and `user_data` don't hit dead ends.

* **Repo Hygiene:** `asdf set` sets the right Terraform version per folder, and `.gitignore` keeps `.terraform/`, `*.tfstate*`, and local temp/cache files out of Git.

## Things to Watch Out For

* **Match the S3 URL to `eu-west-1`:** If you change the region, update the `wget` URL in `user_data` to match the target region's S3 bucket so downloads don't fail or cross regions.

* **VPC DNS Settings:** Keep `enable_dns_support = true` and `enable_dns_hostnames = true` enabled on the VPC so `private_dns_enabled = true` resolves endpoint DNS names properly.

* **Reading Root Logs in Session Manager:** Sessions start as `ssm-user`, so use `sudo cat /var/log/user-data.log` when checking user data logs.

* **Clean Up Costs Properly:**

  * Run `terraform destroy` when finished so EC2 instances and Interface VPC Endpoints don't keep running.

  * Packer AMIs and their EBS snapshots stay in your account after `terraform destroy`, so deregister the AMI and delete the snapshot in `eu-west-1` if you don't need them anymore.

## Terraform Resources

| Area | Resource / Data Source | Role |
| :--- | :--- | :--- |
| **VPC & Subnets** | `aws_vpc.frontend_vpc`, `aws_subnet.frontend_private_subnet01..03`, `aws_route_table.frontend_private_rtb01..03` | `10.0.0.0/16` VPC, three private subnets (`10.0.253.0/24`–`10.0.255.0/24`), and route tables |
| **IAM** | `aws_iam_role.session_manager_role`, `aws_iam_role_policy_attachment.session_manager_policy`, `aws_iam_instance_profile.session_manager_profile` | EC2 role and profile with `AmazonSSMManagedInstanceCore` |
| **Security Groups** | `aws_security_group.session_manager_sg`, `aws_security_group.vpc_endpoint_sg` | Outbound TCP `443` from EC2 to endpoints/S3; inbound TCP `443` to endpoints from `10.0.0.0/16` |
| **Interface Endpoints** | `aws_vpc_endpoint.ssm`, `aws_vpc_endpoint.ssm_messages`, `aws_vpc_endpoint.ec2_messages` | PrivateLink endpoints for SSM control and session traffic |
| **Gateway Endpoint** | `aws_vpc_endpoint.s3_gateway` | S3 route-table endpoint for downloading `amazon-ssm-agent.deb` |
| **EC2 Instances** | `aws_instance.frontend_private_instance01..03` | Custom no-SSM Ubuntu AMI (`instance01`), Ubuntu 24.04 (`instance02`), Amazon Linux 2 (`instance03`) |

## How to Run

### Prerequisites

* Terraform `>= 1.12.0` (`asdf` with `1.16.5`)

* Packer (optional, only if building the custom AMI again)

* AWS CLI configured for `eu-west-1`

* AWS Session Manager Plugin installed locally

### Deploy

```bash
terraform init
terraform validate
terraform plan
terraform apply
```

### Connect & Verify

```bash
terraform output instance_ids
aws ssm start-session --target <INSTANCE_ID>
```

Inside the instance:

```bash
ip addr
systemctl status amazon-ssm-agent --no-pager
sudo cat /var/log/user-data.log
```

### Destroy

```bash
terraform destroy
```