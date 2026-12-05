# M0 Foundation: requirements

Status: **approved by owner (2026-12-04)**
Sources: `docs/roadmap.md` (M0), `docs/specs/architecture.md`, `docs/specs/infra.md`, `infra/AGENTS.md`, ADR 0001, 0010, 0013.

M0 delivers the repo, tooling, CI and Terraform basics. **No product features.** Nothing from M1 or later (zod schemas, CEL, engine logic, React app, Hono server, Bedrock, DynamoDB) is in scope.

Acceptance criteria use EARS style. "The workspace" means the pnpm monorepo; "the owner" applies Terraform, agents never do.

---

## R1. Workspace skeleton
**As** the owner, **I want** a pnpm workspace with one empty package per planned package, **so that** later milestones add code without restructuring.

- **R1.1** THE workspace SHALL contain the packages `apps/web`, `apps/api`, `packages/schema`, `packages/engine`, `packages/ui`, `packages/kb` and `packages/compiler`, as listed in `docs/specs/architecture.md`.
- **R1.2** Each package SHALL be named `@aid20/<dir-name>`, be `private: true`, have `type: "module"`, and expose a single entry point `src/index.ts`.
- **R1.3** Each package SHALL declare its internal dependencies with `workspace:*` exactly as the architecture's dependency rules allow, and no others.
- **R1.4** M0 packages SHALL have no third-party runtime dependencies. Dev tooling lives in the root `package.json`.
- **R1.5** WHEN `pnpm install --frozen-lockfile` is run on a clean checkout with Node 26 (ADR 0014), THE workspace SHALL install without errors or prompts.
- **R1.6** THE root `package.json` SHALL pin the pnpm version (`packageManager`) and require Node 26 (`engines.node`), and the repo SHALL contain a `.node-version` file with the Node major version.

## R2. TypeScript strict
**As** a developer, **I want** strict type checking across all packages, **so that** errors are caught before tests run.

- **R2.1** THE workspace SHALL have a shared base `tsconfig` with `strict: true` and the additional strictness flags listed in the design. Every package SHALL extend it.
- **R2.2** WHEN `pnpm typecheck` is run, THE workspace SHALL type-check every package and exit non-zero if any package has a type error.
- **R2.3** Packages SHALL import each other from source (no build step), so a change in one package is visible to dependants without rebuilding.
- **R2.4** WHEN code in `packages/engine` references Node globals or modules (`process`, `node:fs`, …) or DOM globals (`window`, `fetch`, …), THE typecheck or lint SHALL fail. (Purity guard for `packages/engine/AGENTS.md`; the full guard against `Date`/`Math.random` is a lint rule, see R3.4.)

## R3. Lint and format (Biome)
**As** a developer, **I want** one tool for lint and format, **so that** style is never a review topic.

- **R3.1** THE workspace SHALL have a single root Biome config covering all TypeScript, JavaScript and JSON files.
- **R3.2** WHEN `pnpm lint` is run, THE workspace SHALL report lint and formatting problems without changing files and exit non-zero if any exist.
- **R3.3** WHEN `pnpm format` is run, THE workspace SHALL apply safe fixes and formatting in place.
- **R3.4** WHEN code in `packages/engine` imports a Node built-in module, or uses the `Date` global, THE lint SHALL fail.

## R4. Tests (Vitest)
**As** a developer, **I want** one test command for the whole workspace, **so that** CI and local runs match.

- **R4.1** WHEN `pnpm test` is run, THE workspace SHALL run every package's tests in a single Vitest invocation and exit non-zero on any failure.
- **R4.2** Each package SHALL contain at least one smoke test proving its entry point can be imported.
- **R4.3** `packages/engine` tests SHALL run in an environment with no DOM (`node` environment). (Browser-compat testing is M2.)

## R5. One check command
**As** the owner, **I want** `pnpm check` to run exactly what CI runs, **so that** a green local check means a green CI.

- **R5.1** WHEN `pnpm check` is run, THE workspace SHALL run Biome (read-only), typecheck and tests, in that order, and exit non-zero if any step fails.
- **R5.2** THE CI workflow SHALL run the same three steps as `pnpm check`, using the same package scripts.

## R6. Code CI (`ci.yml`)
**As** the owner, **I want** every PR and every push to `main` checked automatically.

- **R6.1** WHEN a pull request is opened or updated, or a commit is pushed to `main`, THE `ci.yml` workflow SHALL run install → Biome → typecheck → test.
- **R6.2** THE workflow SHALL use the Node and pnpm versions pinned in the repo (R1.6), not separate copies.
- **R6.3** THE workflow SHALL install with `--frozen-lockfile`, so a stale lockfile fails CI.
- **R6.4** THE workflow SHALL run with `contents: read` permissions only, and SHALL cancel superseded runs on the same branch.
- **R6.5** THE workflow SHALL NOT need any secrets or AWS access.

## R7. Terraform bootstrap: state bucket
**As** the owner, **I want** an S3 bucket for Terraform state, created once by hand, **so that** every other Terraform root keeps its state remotely and safely.

- **R7.1** THE `infra/bootstrap/` root SHALL use **local** state and be applied once by the owner.
- **R7.2** THE state bucket SHALL have versioning enabled, default server-side encryption, all four public-access-block settings on, and object ownership set to bucket-owner-enforced (ACLs disabled).
- **R7.3** THE state bucket SHALL deny any request not made over TLS.
- **R7.4** THE state bucket SHALL be protected from accidental `terraform destroy` (`prevent_destroy`).
- **R7.5** THE state bucket SHALL expire non-current object versions after a configurable number of days, so old state versions don't accumulate forever.
- **R7.6** THE bootstrap root SHALL output the bucket name and region, which the owner uses to configure `envs/dev`.
- **R7.7** THE bootstrap root SHALL NOT hard-code the AWS account ID; it SHALL read it from `data "aws_caller_identity"`.

## R8. Terraform bootstrap: budget alert
**As** the owner, **I want** an email when spending approaches a limit, **so that** a mistake can't quietly cost money.

- **R8.1** THE bootstrap root SHALL create an AWS Budgets monthly cost budget whose amount is a variable with a low default.
- **R8.2** WHEN actual monthly spend exceeds a configurable percentage of the budget (default 80 %), THE budget SHALL email the configured address.
- **R8.3** WHEN forecasted monthly spend exceeds 100 % of the budget, THE budget SHALL email the configured address.
- **R8.4** THE alert email address SHALL come from a variable set in a git-ignored `terraform.tfvars`; the repo SHALL contain a `terraform.tfvars.example`.

## R9. Terraform `envs/dev`: backend and provider
**As** the owner, **I want** the dev environment wired to remote state with native locking, **so that** later modules can be added safely.

- **R9.1** THE `infra/envs/dev/` root SHALL use the S3 backend with `key = "dev/terraform.tfstate"` and `use_lockfile = true`, and SHALL NOT use a DynamoDB lock table.
- **R9.2** THE backend bucket name SHALL NOT be committed with a real account-specific value; it SHALL be supplied at `terraform init` time (a git-ignored `backend.hcl` locally, a CLI flag in CI), with a committed `backend.hcl.example`.
- **R9.3** THE root SHALL pin `required_version >= 1.10` and the AWS provider to `~> 6.27`, and SHALL commit `.terraform.lock.hcl`.
- **R9.4** THE AWS provider SHALL set `default_tags` `project = "aid20"`, `env = "dev"`, `managed-by = "terraform"`.
- **R9.5** THE region SHALL be a variable defaulting to `us-west-2`.
- **R9.6** Before R10 is added, WHEN the owner runs `terraform plan`, THE plan SHALL show no resource changes (data sources and outputs only).

## R10. Terraform `modules/github-oidc`: CI plan role
**As** the owner, **I want** GitHub Actions to authenticate to AWS without stored keys and with read-only rights, **so that** CI can run `terraform plan` safely.

- **R10.1** THE module SHALL create an IAM OIDC identity provider for `https://token.actions.githubusercontent.com` with audience `sts.amazonaws.com`.
- **R10.2** THE module SHALL create an IAM role `aid20-<env>-ci-plan` that only GitHub OIDC tokens can assume, and only when the token's `aud` is `sts.amazonaws.com` and its `sub` matches pull-request workflows of the configured repository.
- **R10.3** THE role SHALL be allowed to read state (`s3:ListBucket` on the bucket for the env's prefix, `s3:GetObject` on the state key) and to write and delete **only** the lock file (`<key>.tflock`).
- **R10.4** THE role SHALL be allowed only the read actions needed to refresh the resources `envs/dev` manages, scoped to specific ARNs or name prefixes. No `*` action and no `*` action on `*` resource.
- **R10.5** THE role SHALL NOT be able to modify any resource other than the lock file.
- **R10.6** THE module SHALL have `main.tf`, `variables.tf`, `outputs.tf`, `versions.tf` and a `README.md` (purpose, inputs, outputs), and SHALL output the role ARN.
- **R10.7** `envs/dev` SHALL instantiate the module and output the role ARN.

## R11. Infra CI (`infra.yml`)
**As** the owner, **I want** formatting, validation and a plan on every infra PR, **so that** I review the plan before applying locally.

- **R11.1** WHEN a pull request changes files under `infra/` or the workflow file itself, THE `infra.yml` workflow SHALL run.
- **R11.2** THE workflow SHALL run `terraform fmt -check -recursive` on `infra/` and fail if formatting differs.
- **R11.3** THE workflow SHALL run `terraform init -backend=false` and `terraform validate` for `infra/bootstrap`, `infra/envs/dev` and each module under `infra/modules/`.
- **R11.4** THE workflow SHALL assume the CI plan role via OIDC (no long-lived AWS keys) and run `terraform plan` for `infra/envs/dev`.
- **R11.5** WHEN the plan finishes (success or failure), THE workflow SHALL post the plan output as a PR comment, updating its own earlier comment on that PR instead of adding a new one each run.
- **R11.6** IF the plan role ARN is not yet configured in the repository, THEN THE workflow SHALL skip the plan job with a visible notice instead of failing.
- **R11.7** THE workflow SHALL NOT run `terraform apply` or `destroy` under any condition.
- **R11.8** THE workflow SHALL use the Terraform version pinned in the repo.

## R12. Repo hygiene
- **R12.1** THE `.gitignore` SHALL exclude `node_modules/`, build output, coverage, `.env*`, `.terraform/`, `*.tfstate*`, `*.tfvars` (but not `*.tfvars.example`), `backend.hcl` (but not `backend.hcl.example`), and `*.pdf`.
- **R12.2** `.terraform.lock.hcl` files SHALL be committed.
- **R12.3** No secret, credential, account ID or real email address SHALL be committed.

## R13. Documentation
- **R13.1** WHEN M0 is complete, THE Commands section of `AGENTS.md` SHALL list the real commands, and only commands that exist.
- **R13.2** Every Terraform resource type and concept SHALL carry a short explanatory comment on its first use (per `infra/AGENTS.md`).
- **R13.3** `infra/README.md` SHALL explain, in order, how the owner installs Terraform, configures the AWS profile, applies bootstrap, initialises and applies `envs/dev`, and configures the GitHub repository variables for CI.

---

## Exit criteria (from the roadmap)
- `pnpm check` is green locally and in CI.
- The owner has run `terraform apply` for `bootstrap` and `envs/dev`.
- Plans appear as comments on infra PRs.
