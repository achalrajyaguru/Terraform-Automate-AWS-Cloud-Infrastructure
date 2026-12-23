# Terraform: Automate AWS Cloud Infrastructure

A load-balanced, auto-scaling web tier on AWS, written in Terraform and tested without an AWS account.

It started in 2020 as my first Terraform project: one Ubuntu server running Apache in a VPC, following a tutorial. Coming back to it, the config no longer even parsed. This repo is the rebuild: fixed, hardened, split into modules, made highly available, and covered by tests that run in CI on every pull request.

```
internet ──► Application Load Balancer ──► Auto Scaling group (2–4 × Ubuntu 24.04 + Apache)
                (2 availability zones)        replaces unhealthy servers, scales on CPU
```

## Architecture

```mermaid
flowchart TB
    user([Visitor]) -->|HTTP :80| alb

    subgraph vpc["VPC 10.0.0.0/16"]
        igw[Internet gateway]
        subgraph aza["AZ a · public subnet 10.0.1.0/24"]
            web1[EC2 web server]
        end
        subgraph azb["AZ b · public subnet 10.0.2.0/24"]
            web2[EC2 web server]
        end
        alb[Application Load Balancer<br/>sg: 80 from anywhere]
        alb -->|:80, only from ALB sg| web1
        alb -->|:80, only from ALB sg| web2
    end

    asg[[Auto Scaling group<br/>min 2 · max 4 · CPU target 50%]] -.manages.-> web1 & web2
    ssm[[SSM Session Manager]] -.shell, no SSH.-> web1 & web2
    web1 & web2 -->|apt, SSM| igw
```

Each server's page says which instance and availability zone answered it. Refresh the load balancer URL a few times and you'll see it change.

### Code layout

```mermaid
flowchart LR
    root["root module<br/>main.tf · variables.tf · outputs.tf"] --> net["modules/network<br/>VPC · IGW · subnets per AZ · routes"]
    root --> web["modules/web<br/>ALB · target group · launch template<br/>ASG · scaling policy · IAM role"]
    net -- vpc_id, subnet_ids --> web
    env["environments/<br/>dev.tfvars · prod.tfvars"] -.-> root
```

```
├── main.tf, variables.tf, outputs.tf, providers.tf, versions.tf
├── moved.tf                  state migrations from the old resource names
├── terraform.tfvars          defaults (two subnets)
├── environments/             dev.tfvars, prod.tfvars
├── modules/
│   ├── network/              + tests/network.tftest.hcl
│   └── web/                  + tests/web.tftest.hcl, user_data.sh.tftpl
└── tests/plan.tftest.hcl     whole-stack plan, run per environment
```

## What changed from the 2020 version

| | 2020 | Now |
|---|---|---|
| **Runs?** | No. A leftover tutorial block caused a parse error, and `vpc = true` on the EIP was removed from the provider | Yes, on Terraform ≥ 1.9 and AWS provider 6.x, with a committed lock file |
| **Credentials** | `access_key` / `secret_key` fields in `main.tf` | Read from the AWS CLI profile or environment |
| **Servers** | 1 instance, 1 AZ, elastic IP | ALB + Auto Scaling group across 2–3 AZs, ELB health checks, rolling instance refresh, CPU target tracking |
| **Shell access** | SSH open to `0.0.0.0/0` with a key pair | SSM Session Manager. No port 22, no key |
| **Open ports** | 22, 80, 443 to the world (nothing served 443) | 80 on the ALB only. Instances accept traffic from the ALB's security group and nothing else |
| **Instance security** | Defaults | IMDSv2 required (hop limit 1), encrypted gp3 root volume |
| **AMI** | Hard-coded Ubuntu 18.04 id that only existed in us-east-1 | Looks up the latest Canonical Ubuntu 24.04 in any region |
| **Variables** | `subnet_prefix` set in tfvars but never declared, so silently ignored | Typed and validated variables. Every subnet in the list gets built, one per AZ |
| **Structure** | One `main.tf` | `network` and `web` modules, dev/prod environments, `moved` blocks so old states upgrade in place |
| **Checks** | None | fmt, validate, tflint, Trivy and `terraform test` on every PR |

## Testing without an AWS account

Every pull request runs this pipeline:

```mermaid
flowchart LR
    pr[Pull request] --> fmt[terraform fmt -check] --> val[terraform validate] --> t1[module tests<br/>mocked provider] --> t2[plan each<br/>environment, mocked] --> lint[tflint<br/>all rules]
    pr --> trivy[Trivy<br/>HIGH/CRITICAL fail]
```

The tests use `terraform test` with `mock_provider "aws"`, so they build the full resource graph with fake IDs and never call AWS. They check the properties that would hurt if someone broke them later:

- **network**: subnets go round-robin across AZs, outputs keep their order, the default route points at the internet gateway, subnets don't auto-assign public IPs, and bad CIDRs are rejected.
- **web**: instances are only reachable from the ALB's security group, IMDSv2 and hop limit 1 are set, root volumes are encrypted, the ASG spans every subnet with ELB health checks, the listener forwards on 80, the startup page renders, and the input validations (at least 2 subnets, desired capacity within min/max) hold.
- **whole stack**: plans with `terraform.tfvars`, `dev.tfvars` and `prod.tfvars`, and checks that every subnet sits inside the VPC range.

To make sure the tests aren't just passing by default, I turned IMDSv2 off and the suite failed. I did the same with a subnet outside the VPC.

Trivy findings that are accepted on purpose are listed in [`.trivyignore`](.trivyignore) with the reason for each: open egress (no NAT gateway), a public ALB (it's the website), and HTTP without TLS (no domain for a certificate).

```bash
terraform -chdir=modules/network init -backend=false && terraform -chdir=modules/network test
terraform -chdir=modules/web init -backend=false && terraform -chdir=modules/web test
terraform init -backend=false && terraform test -var-file=environments/prod.tfvars
```

## Deploying it

You'll need Terraform ≥ 1.9 and AWS credentials (`aws configure` or `AWS_PROFILE`).

```bash
terraform init
terraform apply                       # defaults from terraform.tfvars
terraform output url                  # open it; refresh to see servers take turns
```

Separate environments, each with its own state:

```bash
terraform workspace select -or-create dev
terraform apply -var-file=environments/dev.tfvars

terraform workspace select -or-create prod
terraform apply -var-file=environments/prod.tfvars
```

Get a shell on a server (no SSH needed; requires the Session Manager plugin for the AWS CLI):

```bash
aws ssm start-session --target <instance-id>
```

Tear everything down:

```bash
terraform destroy
```

### Inputs

| Variable | Default | |
|---|---|---|
| `region` | `us-east-1` | |
| `name` | `web` | prefix for every resource; the first 6 characters name the ALB |
| `environment` | `dev` | used in tags |
| `vpc_cidr` | `10.0.0.0/16` | |
| `subnet_prefix` | two /24s | list of `{ name, cidr_block }`, at least two |
| `az_count` | `2` | zones to spread subnets over (≥ 2) |
| `instance_type` | `t3.micro` | |
| `min_size` / `max_size` / `desired_capacity` | `2` / `4` / `2` | desired must sit between min and max |

Outputs: `url`, `asg_name`, `vpc_id`, `subnet_ids`.

### What it costs

Roughly, in us-east-1 with the defaults:

| | per month |
|---|---|
| Application Load Balancer | ~$16 + traffic |
| 2 × t3.micro | ~$15 (one is free-tier eligible on new accounts) |
| Public IPv4 addresses (ALB + instances) | ~$3.60 each |
| NAT gateway | $0: deliberately not used |

Leaving out the NAT gateway saves about $32/month. The trade-off is that instances need public IPs to reach apt and SSM. Their security group still only lets the load balancer in.

## Upgrading from the old version

If you applied the 2020 config, `moved.tf` maps the old addresses (`aws_vpc.prod-vpc`, `aws_subnet.subnet-1`, …) to their new homes in the modules, so the VPC, gateway, route table and subnet are kept. The single instance, its network interface, its elastic IP and the old security group have no equivalent in the new design, so they are destroyed and replaced by the load-balanced group. Run `terraform plan` first and read it.

## What I'd add next

- HTTPS: an ACM certificate and a 443 listener, with port 80 redirecting to it. It needs a domain.
- Private subnets for the servers behind a NAT gateway or VPC endpoints, once the budget allows.
- Remote state in S3 with locking, instead of local state per workspace.
- VPC flow logs.
