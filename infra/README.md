# infra/: owner runbook

Terraform for aid20's AWS resources. Specs: `docs/specs/infra.md`. Agent rules: `infra/AGENTS.md`.

**Who runs what.** Agents and CI only run `fmt`, `validate`, `init -backend=false` and `plan`. **The owner runs every `apply`** from their own machine, after reading the plan. There is no apply in CI during the POC (ADR 0010).

Follow the sections in order the first time. Later sections are filled in as the M0 tasks that need them land.

| # | Section | Status |
|---|---|---|
| 1 | [Install Terraform](#1-install-terraform) | ready |
| 2 | [Configure the AWS profile](#2-configure-the-aws-profile) | ready |
| 3 | [Apply bootstrap](#3-apply-bootstrap) | arrives with M0 task 9 |
| 4 | [Initialise and apply envs/dev](#4-initialise-and-apply-envsdev) | arrives with M0 task 10 |
| 5 | [Enable CI plans](#5-enable-ci-plans) | arrives with M0 task 13 |

## Layout

```
infra/
  .terraform-version   the one Terraform version for this repo (tfenv and CI read it)
  bootstrap/           state bucket + budget alert; LOCAL state; applied once     [M0]
  modules/
    github-oidc/       GitHub OIDC provider + read-only CI plan role                [M0]
  envs/
    dev/               root module for the dev environment; state in S3            [M0]
```

A **root module** is a directory you run `terraform` in. It has its own state. A **module** (under `modules/`) is a reusable building block that root modules call. `bootstrap/` and `envs/dev/` are roots; `modules/*` are not run directly.

## 1. Install Terraform

The repo pins one Terraform version in `infra/.terraform-version`. CI uses exactly that version, so match it locally.

We use **tfenv**, a small version manager that reads `.terraform-version` automatically. Install it into `~/.local/bin`, not with apt. VS Code runs as a Flatpak, and its sandbox can't see binaries in the host's `/usr/bin`. It can see `~/.local/bin`, so both a host terminal and VS Code (including agents) get the same `terraform`.

```sh
git clone --depth=1 https://github.com/tfutils/tfenv.git ~/.tfenv
mkdir -p ~/.local/bin
ln -s ~/.tfenv/bin/* ~/.local/bin/
# Make sure ~/.local/bin is on PATH (add to ~/.bashrc if it isn't):
export PATH="$HOME/.local/bin:$PATH"

cd infra
tfenv install        # installs the version in .terraform-version
terraform version    # must match infra/.terraform-version
```

When `.terraform-version` changes (a deliberate upgrade PR), run `tfenv install` again in `infra/`.

## 2. Configure the AWS profile

Terraform uses your normal AWS CLI credentials. This project uses a **named profile**, `aid20` (IAM Identity Center / SSO). Credentials and account IDs are never written into the repo; Terraform reads the account ID at run time.

Install AWS CLI v2 if needed (https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html). If you don't have the profile yet, create it once:

```sh
aws configure sso --profile aid20
```

Before each Terraform session, sign in and point Terraform at the profile:

```sh
aws sso login --profile aid20          # opens a browser; sessions expire after some hours
export AWS_PROFILE=aid20               # Terraform and the AWS CLI both read this
aws sts get-caller-identity            # sanity check: shows the account and role you're using
```

If a Terraform command fails with an expired-token or "no valid credential sources" error, run `aws sso login --profile aid20` again.

## 3. Apply bootstrap

_Arrives with M0 task 9._ Creates the S3 bucket that holds all other Terraform state, plus a monthly AWS Budgets alert. Uses **local** state and is applied once.

## 4. Initialise and apply envs/dev

_Arrives with M0 task 10._ Connects `envs/dev` to the state bucket and applies it for the first time.

## 5. Enable CI plans

_Arrives with M0 task 13._ Applies the GitHub OIDC module and sets the GitHub repository variables CI needs to run `terraform plan` on infra PRs.
