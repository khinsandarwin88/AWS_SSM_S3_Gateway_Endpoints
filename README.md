# AWS SSM Session Manager + S3 Gateway Endpoint Demo

## Overview

This repository demonstrates how to set up AWS Systems Manager Session Manager for secure shell access to private EC2 instances without requiring SSH keys, bastion hosts, or direct internet connectivity. The infrastructure is built using Terraform and showcases best practices for secure, private instance management in AWS.

## What This Repository Is About

This project provides a complete infrastructure-as-code solution for:

- **Secure Remote Access**: Connect to private EC2 instances using AWS Session Manager without exposing them to the internet
- **Zero Trust Architecture**: No SSH keys, no bastion hosts, no direct internet access required
- **Custom AMI Integration**: Demonstrates how to install SSM Agent on custom AMIs that don't have it pre-installed
- **VPC Endpoints**: Private connectivity to AWS services without internet gateway dependency
- **S3 Gateway Endpoint**: Cost-effective S3 access for downloading SSM Agent packages

## High Level Architecture
* VPC Interface Endpoints and S3 Gateway Endpoints work differently:
    * Interface Endpoints use AWS PrivateLink to communicate with AWS services
    * Interface Endpoints create network interfaces in your subnets and use AWS PrivateLink
    * S3 Gateway Endpoint routes traffic directly to S3 buckets via route table entries, not through a centralized endpoint
    * S3 Gateway Endpoint works through route table entries to direct S3 traffic through AWS backbone

```
┌───────────────────────────────────────────────────────────────┐
│                        AWS Region (ap-southeast-1)            │
│                                                               │
│  ┌────────────────────────────────────────────────────────┐   │
│  │                    VPC (10.0.0.0/16)                   │   │
│  │                                                        │   │
│  │  ┌─────────────────┐  ┌─────────────────┐              │   │
│  │  │ Private Subnet  │  │ Private Subnet  │              │   │
│  │  │   10.0.253.0/24 │  │   10.0.254.0/24 │              │   │
│  │  │                 │  │                 │              │   │
│  │  │ ┌─────────────┐ │  │ ┌─────────────┐ │              │   │
│  │  │ │EC2 Instance │ │  │ │EC2 Instance │ │              │   │
│  │  │ │(Custom AMI) │ │  │ │(Ubuntu 24.04)││              │   │
│  │  │ │SSM Agent    │ │  │ │SSM Agent    │ │              │   │
│  │  │ └─────────────┘ │  │ └─────────────┘ │              │   │
│  │  └─────────────────┘  └─────────────────┘              │   │
│  │           │                     │                      │   │
│  │           └─────────┬───────────┘                      │   │
│  │                     │                                  │   │
│  │                     ▼                                  │   │
│  │  ┌─────────────────────────────────────────────────┐   │   │
│  │  │          Interface VPC Endpoints                │───┼───┼─▶ ┌────────────────┐
│  │  │         (AWS PrivateLink)                       │   │   │   │ AWS PrivateLink│
│  │  │  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐│   │   │   │                │
│  │  │  │     SSM     │ │ SSM Messages│ │EC2 Messages ││   │   │   │ ┌─────────────┐│
│  │  │  │  Interface  │ │  Interface  │ │  Interface  ││   │   │   │ │    SSM      ││
│  │  │  │  Endpoint   │ │  Endpoint   │ │  Endpoint   ││   │   │   │ │   Service   ││
│  │  │  └─────────────┘ └─────────────┘ └─────────────┘│   │   │   │ │             ││
│  │  └─────────────────────────────────────────────────┘   │   │   │ └─────────────┘│
│  │                                                        │   │   └────────────────┘
│  │                                                        │   │            │
│  │  ┌─────────────────────────────────────────────────┐   │   │            ▼
│  │  │            Route Tables                         │   │   │   ┌────────────────┐
│  │  │      (S3 Gateway Endpoint Routes)               │   │   │   │  User's Laptop │
│  │  │                                                 │   │   │   │  AWS CLI +     │
│  │  │  Private Route Tables:                          │   │   │   │  Session Mgr   │
│  │  │  • 10.0.253.0/24                                │   │   │   │  Plugin        │
│  │  │  • 10.0.254.0/24                                │   │   │   └────────────────┘
│  │  │  • 10.0.255.0/24                                │   │   │
│  │  │                                                 │   │   │
│  │  │          ┌─────────────┐                        │   │   │
│  │  │          │ S3 Gateway  │                        │   │   │   ┌─────────────┐
│  │  │          │   Routes    │────────────────────────┼───┼───┼─▶ │ S3 Buckets  │
│  │  │          └─────────────┘                        │   │   │   │             │
│  │  └─────────────────────────────────────────────────┘   │   │   │ (Direct     │
│  └────────────────────────────────────────────────────────┘   │   │  Routing)   │
└───────────────────────────────────────────────────────────────┘   └─────────────┘

```

## Terraform Resources

### Core Infrastructure

- **VPC and Networking**
  - `aws_vpc.frontend_vpc` - Main VPC with DNS support enabled
  - `aws_subnet.frontend_private_subnet01/02/03` - Private subnets across AZs
  - `aws_route_table.frontend_private_rtb01/02/03` - Route tables for private subnets

### IAM and Security

- **IAM Resources**
  - `aws_iam_role.session_manager_role` - EC2 service role for Session Manager
  - `aws_iam_role_policy_attachment.session_manager_policy` - AmazonSSMManagedInstanceCore policy
  - `aws_iam_instance_profile.session_manager_profile` - Instance profile for EC2

- **Security Groups**
  - `aws_security_group.session_manager_sg` - Security group for EC2 instances
  - `aws_security_group.vpc_endpoint_sg` - Security group for VPC endpoints
  - Egress rules for HTTPS (443) and HTTP (80) traffic

### VPC Endpoints

- **Interface Endpoints (AWS PrivateLink)**
  - `aws_vpc_endpoint.ssm` - SSM service endpoint
  - `aws_vpc_endpoint.ssm_messages` - SSM messages endpoint  
  - `aws_vpc_endpoint.ec2_messages` - EC2 messages endpoint
  - These create ENIs in your subnets and use AWS PrivateLink for secure communication

- **Gateway Endpoint (Route Table Integration)**
  - `aws_vpc_endpoint.s3_gateway` - S3 gateway endpoint for cost-effective S3 access
  - This adds routes to your route tables directing S3 traffic to AWS backbone

### EC2 Instances

- **Instance 01** (`aws_instance.frontend_private_instance01`)
  - Custom AMI without pre-installed SSM Agent
  - User data script installs SSM Agent
  - Demonstrates manual SSM Agent installation

- **Instance 02** (`aws_instance.frontend_private_instance02`)
  - Ubuntu 24.04 LTS with pre-installed SSM Agent
  - Ready-to-use Session Manager connectivity

- **Instance 03** (`aws_instance.frontend_private_instance03`)
  - Amazon Linux 2 with pre-installed SSM Agent
  - Alternative Linux distribution example

### AMI Resources

- **Data Sources**
  - `data.aws_ami.fe_private_instance1_ami` - Custom AMI lookup
  - `data.aws_ami.fe_private_instance2_ami` - Ubuntu 24.04 AMI lookup
  - `data.aws_ami.fe_private_instance3_ami` - Amazon Linux 2 AMI lookup

## Key Features

### 1. **Private Instance Access**
- No SSH keys required
- No bastion host needed
- No direct internet connectivity
- IAM-based access control

### 2. **Custom AMI Support**
- Automated SSM Agent installation via user data
- S3 Gateway Endpoint for package downloads

### 3. **Cost Optimization**
- S3 Gateway Endpoint (no data transfer charges)
- Interface endpoints only where necessary
- Minimal security group rules

### 4. **Security Best Practices**
- Least privilege IAM policies
- Private subnets with no internet gateway
- VPC endpoints for AWS service communication
- Security group restrictions

## Usage

1. **Deploy Infrastructure**
   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

2. **Connect to Instances**
   ```bash
   # Get instance IDs from Terraform output
   terraform output instance_ids
   
   # Connect using Session Manager
   aws ssm start-session --target i-1234567890abcdef0
   ```

## Prerequisites

- AWS CLI configured with appropriate permissions
- Session Manager plugin installed locally
- Terraform >= 1.12.0
- IAM permissions for EC2, SSM, VPC, and S3

## Clean Up

```bash
terraform destroy
```

This will remove all created resources and associated costs.
