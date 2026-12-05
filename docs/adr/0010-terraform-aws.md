# 0010: Terraform for AWS; S3 native state locking; S3 Vectors for the Knowledge Base

- Status: accepted
- Date: 2026-11-30

## Context
The owner wants to learn Terraform. The POC needs a Bedrock Knowledge Base cheaply.

## Decision
Terraform in `infra/`, S3 backend with `use_lockfile = true` (no DynamoDB lock table, which is deprecated). One `dev` environment. Bedrock KB uses S3 Vectors as its vector store (supported in the AWS provider since 6.27), not OpenSearch Serverless. CI runs fmt/validate/plan via GitHub OIDC; the owner applies locally. No third-party modules during M0–M3.

## Consequences
Low idle cost; a clear learning path. Manual applies are slower but safer while learning. Revisit CI apply and multiple environments after the POC.
