# Automated AWS Backup Pipeline & Serverless Audit Trail

> 📖 **Full Walkthrough & Architecture Guide:** Read the complete step-by-step build on [Medium](https://medium.com/@zelzz/zero-public-exposure-building-a-private-automated-backup-pipeline-on-aws-7273bc177962).

## Overview
This project implements an automated, secure cloud backup pipeline on AWS (`eu-west-1`). An isolated private EC2 instance generates continuous application logs via `systemd`, compresses and archives them on a `cron` schedule to Amazon S3 over a private **VPC S3 Gateway Endpoint** (with zero public internet traversal), and triggers an event-driven **AWS Lambda** function that logs every backup event to **Amazon DynamoDB** for immutable auditing.

## Architecture
![Architecture Diagram](diagrams/architecture.png)

### Network & Infrastructure Configuration (`eu-west-1`)

| Resource | Name | Details / Configuration | Purpose |
| :--- | :--- | :--- | :--- |
| **VPC** | `backup-pipeline-vpc` | Custom Two-Tier VPC (`eu-west-1`) | Network isolation for compute & storage traffic |
| **Gateway Endpoint** | `s3-gateway-endpoint` | Private route to `com.amazonaws.eu-west-1.s3` | Enables private S3 uploads after NAT Gateway removal |
| **Compute (Bastion)** | `bastion-host` | Ubuntu 24.04 LTS (`t3.micro`), Public Subnet | Hardened SSH entry point for administration |
| **Compute (Private)** | `private-server` | Ubuntu 24.04 LTS (`t3.micro`), Private Subnet | Runs `data-generator.service` and `backup.sh` cron job |
| **Storage** | `backup-pipeline-storage` | Amazon S3 Bucket (Block Public Access enabled) | Stores timestamped `.tar.gz` log archives |
| **Serverless Compute** | `backup-audit-trail` | AWS Lambda (Triggered by `s3:ObjectCreated:Put`) | Parses S3 event metadata and writes audit records |
| **Audit Database** | `backup-log` | Amazon DynamoDB Table | Stores immutable backup audit trail entries |

---

## Core Pipeline Components

### 1. Continuous Log Generation (`systemd`)
- Configured `data-generator.service` to run continuously on `private-server`, writing simulated application events to `/var/app/data/app.log`.

### 2. Automated Archiving & S3 Upload (`cron` + Bash)
- Scheduled `scripts/backup.sh` via root `crontab` to package `/var/app/data/app.log` into timestamped `.tar.gz` archives and upload them to `s3://backup-pipeline-storage` via the AWS CLI.

### 3. Least-Privilege IAM Policy (`iam/private-server-s3-policy.json`)
- Attached an IAM instance profile to `private-server` granting `s3:PutObject` on `backup-pipeline-storage/*` while explicitly denying or omitting `s3:DeleteObject` so compromised compute credentials cannot erase existing backups.

### 4. Event-Driven Serverless Audit Trail (`Lambda` + `DynamoDB`)
- Configured an S3 Event Notification (`PutObject`) to invoke `backup-audit-trail`, which extracts the bucket name, object key, file size, and timestamp and writes an audit item into the `backup-log` DynamoDB table.

---

## Key Security & Production Takeaways
- **Private Data Plane:** Removing the NAT Gateway after package installation and routing S3 traffic through a **VPC Gateway Endpoint** eliminates NAT data-processing costs and keeps backup traffic strictly inside the AWS backbone network.
- **Write-Only Backup Posture:** Separating `s3:PutObject` permissions from delete permissions protects historical archives against accidental or malicious deletion from the source server.
- **Cost Management:** All EC2 instances, VPC resources, S3 objects, Lambda functions, and DynamoDB tables were torn down in dependency order immediately after validation.
