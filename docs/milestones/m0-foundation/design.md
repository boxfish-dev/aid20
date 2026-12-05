# M0 Foundation: design

Status: **approved by owner (2026-12-04)**
Satisfies: `requirements.md` (R1–R13). Open questions and assumptions are at the end.

---

## 1. Workspace layout

```
/
├── AGENTS.md, CLAUDE.md
├── package.json              root: scripts + all dev tooling, packageManager, engines
├── pnpm-workspace.yaml       packages: apps/*, packages/*
├── pnpm-lock.yaml
├── .node-version             26
├── .gitignore
├── .editorconfig             indentation/newlines for editors Biome doesn't cover (md, yaml, tf)
├── biome.json
├── tsconfig.base.json        shared compiler options
├── tsconfig.json             solution file: references every package (editor + `tsc -b`)
├── vitest.config.ts          one Vitest run across all packages ("projects")
├── .github/workflows/
│   ├── ci.yml
│   └── infra.yml
├── apps/
│   ├── web/                  @aid20/web
│   └── api/                  @aid20/api
├── packages/
│   ├── schema/               @aid20/schema
│   ├── engine/               @aid20/engine   (AGENTS.md + CLAUDE.md already exist)
│   ├── ui/                   @aid20/ui
│   ├── kb/                   @aid20/kb
│   └── compiler/             @aid20/compiler
├── content/                  not created in M0 (M1 adds content/srd-5.2/)
├── infra/                    see §5
└── docs/
```

`content/` is intentionally not created: an empty directory can't be committed, and its contents are M1.

## 2. Package skeletons (R1, R2.3)

Every package has the same four files:

```
<pkg>/
  package.json
  tsconfig.json
  src/index.ts
  src/index.test.ts
```

**package.json** (engine shown):
```json
{
  "name": "@aid20/engine",
  "version": "0.0.0",
  "private": true,
  "type": "module",
  "exports": { ".": "./src/index.ts" },
  "scripts": { "typecheck": "tsc --noEmit" },
  "dependencies": { "@aid20/schema": "workspace:*" }
}
```

**Source-first exports (no build step).** `exports` points at the `.ts` source. Vite, Vitest and `tsc` (with `moduleResolution: "bundler"`) all read TypeScript source directly, so there is nothing to build or watch between packages. When `apps/api` needs to run on Node (M4) it uses `tsx` or a bundler; Lambda packaging is "later". This is the simplest setup that works for M0–M2 and is easy to change by adding a build step to individual packages if needed.

**src/index.ts**: a single placeholder export so the package has a real module to import and test:
```ts
/** Placeholder until M1. Lets the workspace, typecheck and tests prove wiring. */
export const packageName = "@aid20/engine";
```
M1 deletes these placeholders.

**Internal dependencies** (R1.3), straight from `architecture.md`:

| Package | depends on |
|---|---|
| schema | – |
| engine | schema |
| ui | schema, engine |
| kb | – |
| compiler | schema, engine, kb |
| web | ui, engine, schema |
| api | engine, schema, kb |

**No framework dependencies in M0.** `apps/web` gets no Vite/React and `apps/api` gets no Hono yet; those arrive with the milestones that use them (M2, M4). Both apps are plain TypeScript packages in M0. Consequence: there is no `pnpm dev` in M0 (see open question Q6).

## 3. Tool configs

### 3.1 Root package.json (R1.4, R1.6, R5)
```json
{
  "name": "aid20",
  "private": true,
  "type": "module",
  "packageManager": "pnpm@12.26.0",
  "engines": { "node": ">=26 <27" },
  "scripts": {
    "lint": "biome check .",
    "format": "biome check --write .",
    "typecheck": "pnpm -r --parallel typecheck",
    "test": "vitest run",
    "check": "pnpm lint && pnpm typecheck && pnpm test"
  },
  "devDependencies": {
    "@biomejs/biome": "<exact>",
    "typescript": "<exact>",
    "vitest": "<exact>",
    "@types/node": "^26"
  }
}
```
- Dev tools are pinned to **exact** versions (latest stable at implementation time). Upgrades are deliberate commits.
- `pnpm@12.26.0` (upgraded from 11.7.0 on 2026-12-04, see Q12). Corepack/`pnpm/action-setup` read `packageManager`, so CI uses the same version (R6.2). pnpm 12 also records its own binary, with integrity hashes, in `pnpm-lock.yaml` (`packageManagerDependencies`).
- `typecheck` runs `tsc --noEmit` in each package. Per-package runs mean each package is checked against **its own** `lib`/`types` settings, which is what makes the engine purity guard work (§3.2).

### 3.2 TypeScript (R2)
`tsconfig.base.json`:
```jsonc
{
  "compilerOptions": {
    "target": "ES2023",
    "lib": ["ES2023"],
    "module": "ESNext",
    "moduleResolution": "bundler",
    "strict": true,
    "noUncheckedIndexedAccess": true,     // arr[i] is T | undefined
    "exactOptionalPropertyTypes": true,   // `x?: T` doesn't accept explicit undefined
    "noImplicitOverride": true,
    "noFallthroughCasesInSwitch": true,
    "verbatimModuleSyntax": true,         // `import type` required for types
    "isolatedModules": true,
    "skipLibCheck": true,
    "noEmit": true,
    "types": []                           // no ambient globals unless a package opts in
  }
}
```
Per-package `tsconfig.json` extends the base and only adds what that package's runtime has:

| Package | `lib` | `types` | why |
|---|---|---|---|
| engine, schema | ES2023 | none | pure; runs in browser and Node |
| ui, web | ES2023, DOM, DOM.Iterable | none | browser |
| api, kb, compiler | ES2023 | `node` | Node |

**Engine purity guard (R2.4).** Because `packages/engine` has no DOM lib and no `@types/node`, any use of `process`, `Buffer`, `window`, `fetch`, `setTimeout`, or `import "node:fs"` is a **type error**. `Date` and `Math` are part of the ES standard library and can't be removed this way, so they're handled by lint (§3.3).

Test files need Vitest's types; they import `describe/it/expect` from `vitest` explicitly (no globals), so no extra `types` entry is needed.

The root `tsconfig.json` is a "solution" file with `files: []` and `references` to every package, so VS Code's TypeScript server picks up each package's own settings.

### 3.3 Biome (R3)
Single `biome.json` at the root (Biome 2.x):
- Formatter on, 2-space indent, line width 100, double quotes (Biome defaults otherwise).
- Linter: `recommended` rules (`"preset": "recommended"` in Biome 2.6).
- VCS integration on (respects `.gitignore`).
- **Scope:** `files.includes` limits Biome to TS/JS/JSON files (R3.1). Biome 2.6 can also format Markdown and YAML; that's deliberately off so docs aren't reformatted. `.editorconfig` covers them instead.
- **Override for `packages/engine/src/**`** (R3.4):
  - `style/noRestrictedGlobals` with `Date` denied (message points to `packages/engine/AGENTS.md`).
  - `correctness/noNodejsModules` for Node built-ins. It catches both `node:fs` and bare `fs`, which is stronger than a `node:*` import pattern.
  - `style/noRestrictedImports` denying `aws-sdk` and `@aws-sdk/*`.
  - `Math.random` isn't a global, so `noRestrictedGlobals` can't target it. Biome 2.6's `noJsRestrictedProperties` could, but it's still a nursery (unstable) rule. M0 accepts this gap; a check for it fits naturally in M1 alongside the engine code (noted as Q8).

### 3.4 Vitest (R4)
Root `vitest.config.ts` uses Vitest **projects**: one project per package (glob `apps/*`, `packages/*`), so `pnpm test` is a single process that runs everything (R4.1). Default environment is `node` everywhere in M0 (R4.3); `jsdom`/browser mode is added in M2 when there are components.

Smoke test per package (R4.2):
```ts
import { describe, expect, it } from "vitest";
import { packageName } from "./index";

describe("@aid20/engine", () => {
  it("exposes its entry point", () => {
    expect(packageName).toBe("@aid20/engine");
  });
});
```

### 3.5 Other files
- `.gitignore` (R12.1): `node_modules/`, `dist/`, `coverage/`, `.env*` (except `.env.example`), `*.log`, `.DS_Store`, `.terraform/`, `*.tfstate`, `*.tfstate.*`, `*.tfvars` + `!*.tfvars.example`, `backend.hcl` + `!backend.hcl.example`, `crash.log`, `*.tfplan` (saved plans can hold sensitive values; added in task 9), `*.pdf`.
- `.editorconfig`: UTF-8, LF, final newline, 2 spaces (Terraform convention is also 2 spaces).

## 4. Code CI: `.github/workflows/ci.yml` (R5.2, R6)

```yaml
name: ci
on:
  pull_request:
  push:
    branches: [main]
permissions:
  contents: read
concurrency:
  group: ci-${{ github.ref }}
  cancel-in-progress: true
jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: pnpm/action-setup@v4          # version from packageManager
      - uses: actions/setup-node@v4
        with:
          node-version-file: .node-version
          cache: pnpm
      - run: pnpm install --frozen-lockfile
      - run: pnpm exec biome ci .           # like `biome check`, with CI annotations
      - run: pnpm typecheck
      - run: pnpm test
```
- Steps are separate (not one `pnpm check`) so the failing stage is obvious in the Actions UI; they're the same commands `pnpm check` runs. `biome ci` is the read-only CI flavour of `biome check` and adds inline PR annotations.
- Actions are pinned to major-version tags (see Q9 about SHA pinning).

## 5. Terraform

### 5.1 Layout (M0 parts only)
```
infra/
  AGENTS.md, CLAUDE.md          (exist)
  README.md                     owner runbook (R13.3)
  .terraform-version            single pinned Terraform version (used by CI; tfenv reads it too)
  bootstrap/
    versions.tf  main.tf  variables.tf  outputs.tf
    terraform.tfvars.example
    .terraform.lock.hcl
    README.md
  modules/
    github-oidc/
      versions.tf  main.tf  variables.tf  outputs.tf  README.md
  envs/
    dev/
      versions.tf  backend.tf  main.tf  variables.tf  outputs.tf
      backend.hcl.example
      terraform.tfvars.example   (only if a variable has no default, see Q3)
      .terraform.lock.hcl
```
Versions everywhere: `required_version = ">= 1.10"` and `hashicorp/aws ~> 6.27` (R9.3). CI installs the exact version in `infra/.terraform-version` (R11.8).

### 5.2 How state, locking and OIDC fit together

```
 ┌──────────────────────────── owner's laptop (AWS_PROFILE) ────────────────────────────┐
 │                                                                                       │
 │  1. infra/bootstrap ──apply──► S3 state bucket + budget                               │
 │     state: LOCAL file bootstrap/terraform.tfstate (git-ignored, keep it safe)          │
 │                                                                                       │
 │  2. infra/envs/dev ──init (backend.hcl gives bucket name)──► state in S3:             │
 │        s3://<state-bucket>/dev/terraform.tfstate                                       │
 │        lock: s3://<state-bucket>/dev/terraform.tfstate.tflock  (use_lockfile)          │
 │     ──apply──► OIDC provider + aid20-dev-ci-plan role                                  │
 └───────────────────────────────────────────────────────────────────────────────────────┘
                                         │ role ARN → GitHub repo variable
                                         ▼
 ┌──────────────────────────── GitHub Actions (infra.yml, on PR) ───────────────────────┐
 │  job asks GitHub for an OIDC token (id-token: write)                                  │
 │  → sts:AssumeRoleWithWebIdentity on aid20-dev-ci-plan                                 │
 │    (trust policy checks aud = sts.amazonaws.com, sub = repo:<owner>/<repo>:pull_request)│
 │  → short-lived credentials (1 h)                                                      │
 │  → terraform init (bucket via -backend-config) → plan                                 │
 │       reads state, writes+deletes ONLY the .tflock object, reads IAM resources        │
 │  → plan text posted as a PR comment                                                   │
 └───────────────────────────────────────────────────────────────────────────────────────┘
```

Key points:
- **Why bootstrap uses local state:** the state bucket can't store the state of the code that creates it (it doesn't exist yet). Bootstrap is tiny and applied once; its local state file must be kept (e.g. in a password manager or private backup). If it's lost, the bucket and budget can be re-adopted with `terraform import`. See Q4 for the alternative of migrating it into the bucket afterwards.
- **Locking without DynamoDB:** with `use_lockfile = true`, Terraform creates `<key>.tflock` in the same bucket using S3 conditional writes; a second concurrent run fails to create it and waits/errors. That's why the CI role needs write/delete on exactly that one object, even though it's otherwise read-only.
- **Why the bucket name isn't in `backend.tf`:** backend blocks can't use variables, and the bucket name contains the account ID (bucket names are globally unique). We use **partial backend configuration**: `backend.tf` holds `key`, `region`, `use_lockfile`, `encrypt`; the bucket comes from `-backend-config=backend.hcl` locally (git-ignored, copied from `backend.hcl.example`) and `-backend-config="bucket=${{ vars.TF_STATE_BUCKET }}"` in CI (R9.2).
- **The chicken-and-egg of the CI role:** CI can only plan after the owner has applied `envs/dev` once locally (that's what creates the role). Until the role ARN is stored as a repo variable, `infra.yml` skips the plan job (R11.6).

### 5.3 `infra/bootstrap/` (R7, R8)
- **versions.tf**: `terraform { required_version, required_providers }`; no `backend` block, which means local state (comment explains this).
- **Provider**: `aws` with `region = var.aws_region` and `default_tags { project = "aid20", env = "shared", managed-by = "terraform" }`. `env = "shared"` because bootstrap serves all environments (Q2).
- **Data source**: `aws_caller_identity.current` for the account ID (R7.7).
- **State bucket** (one resource per concern; this is how AWS provider v4+ models S3):
  - `aws_s3_bucket.state`: name `aid20-tfstate-${account_id}` (Q2), `lifecycle { prevent_destroy = true }` (R7.4).
  - `aws_s3_bucket_versioning`: Enabled.
  - `aws_s3_bucket_server_side_encryption_configuration`: `AES256` (SSE-S3; free. SSE-KMS adds per-request KMS cost and buys nothing for a single-owner POC).
  - `aws_s3_bucket_public_access_block`: all four `true`.
  - `aws_s3_bucket_ownership_controls`: `BucketOwnerEnforced`.
  - `aws_s3_bucket_policy` built from a `data "aws_iam_policy_document"`: deny `s3:*` when `aws:SecureTransport = false` (R7.3).
  - `aws_s3_bucket_lifecycle_configuration`: expire non-current versions after `var.state_noncurrent_version_days` (default 90), abort incomplete multipart uploads after 7 days (R7.5).
- **Budget**: `aws_budgets_budget` monthly `COST`, `limit_amount = var.monthly_budget_usd` (default `10`), two `notification` blocks: ACTUAL > `var.budget_alert_threshold_percent` (default 80) and FORECASTED > 100, both to `var.budget_alert_email` (R8). No default for the email; it's set in `terraform.tfvars` (git-ignored).
- **Outputs**: `state_bucket_name`, `state_bucket_arn`, `aws_region` (R7.6).
- **Cost**: the state bucket costs cents per month. The first two AWS Budgets are free.

### 5.4 `infra/envs/dev/` (R9)
- **backend.tf**:
  ```hcl
  terraform {
    backend "s3" {
      key          = "dev/terraform.tfstate"
      region       = "us-west-2"
      use_lockfile = true
      encrypt      = true
      # bucket comes from -backend-config (see backend.hcl.example)
    }
  }
  ```
  Backend `region` can't use a variable either; it's literal and must match bootstrap's region.
- **main.tf**: provider with `region = var.aws_region` and `default_tags` (`env = "dev"`); data sources `aws_caller_identity` and `aws_region`; `locals { name_prefix = "aid20-dev" }`.
- **outputs.tf**: `account_id`, `region` (proves plan reads real data with no resources: R9.6).
- After task 13 it also calls `module "github_oidc"` and outputs `ci_plan_role_arn`.
- **No resources** of its own in M0.

### 5.5 `infra/modules/github-oidc/` (R10)
**Inputs**
| Variable | Type | Purpose |
|---|---|---|
| `name_prefix` | string | e.g. `aid20-dev`; role is `${name_prefix}-ci-plan` |
| `github_repository` | string | `owner/repo`, used in the trust policy `sub` |
| `state_bucket_name` | string | for the state-access statements |
| `state_key` | string | e.g. `dev/terraform.tfstate` |

**Resources**
- `aws_iam_openid_connect_provider.github`: URL `https://token.actions.githubusercontent.com`, `client_id_list = ["sts.amazonaws.com"]`. (`thumbprint_list` is optional in provider 6.x; AWS validates GitHub's certificate itself.)
- `aws_iam_role.ci_plan`: name `${name_prefix}-ci-plan`, `max_session_duration = 3600`, trust policy from `data "aws_iam_policy_document"`:
  - Action `sts:AssumeRoleWithWebIdentity`, principal = the OIDC provider ARN.
  - `StringEquals token.actions.githubusercontent.com:aud = sts.amazonaws.com`.
  - `StringEquals token.actions.githubusercontent.com:sub = repo:<owner>/<repo>:pull_request`.
  - Only PR workflows can assume it. Plans on `main` pushes or manual dispatch aren't in scope (Q7).
- `aws_iam_role_policy.ci_plan` (inline policy, one place to read it), statements:
  1. **State read**: `s3:ListBucket` on the bucket ARN with condition `s3:prefix` = the env prefix (`dev/*`); `s3:GetObject` on `arn:aws:s3:::<bucket>/dev/terraform.tfstate`.
  2. **Lock**: `s3:GetObject`, `s3:PutObject`, `s3:DeleteObject` on `arn:aws:s3:::<bucket>/dev/terraform.tfstate.tflock`.
  3. **Identity**: `sts:GetCallerIdentity` (this action doesn't support resource scoping, so `Resource = "*"` here. It's one harmless action, not `*` on `*`).
  4. **Refresh what envs/dev manages**: `iam:GetOpenIDConnectProvider` on the provider ARN; `iam:GetRole`, `iam:ListRolePolicies`, `iam:GetRolePolicy`, `iam:ListAttachedRolePolicies` on `arn:aws:iam::<account>:role/aid20-dev-*`.
- **Outputs**: `role_arn`, `oidc_provider_arn`.

**Why a custom read policy instead of AWS's `ReadOnlyAccess`:** `ReadOnlyAccess` is `Get*/List*/Describe*` on `*`, which includes reading every S3 object, DynamoDB item and log in the account; that violates `infra/AGENTS.md`. It matters because a PR-triggered job runs **code from the PR branch** (workflow steps, and Terraform itself can run code during `plan` via `external` data sources or a malicious provider), so the role's permissions are effectively handed to whatever that branch contains, including a compromised action or dependency. With the custom policy, the worst case is reading a little IAM metadata and the dev state file; with `ReadOnlyAccess` it's reading the rulebook PDFs (M3), character data (M4) and anything else in the account. The cost of least privilege: **every milestone that adds resources must extend statement 4** (e.g. M3 adds S3/S3 Vectors/Bedrock reads). If someone forgets, the CI plan fails with an explicit AccessDenied naming the missing action, which is a loud, easy-to-fix signal. This rule will be added to `infra/AGENTS.md` in task 16.

**Account-wide note:** an AWS account can have only one OIDC provider per URL. It lives in `envs/dev` because that's the only environment; if more environments come later it moves to a shared root. The owner confirmed the account has none yet (Q5), so this module creates it.

### 5.6 Infra CI: `.github/workflows/infra.yml` (R11)

```yaml
name: infra
on:
  pull_request:
    paths: ["infra/**", ".github/workflows/infra.yml"]
permissions:
  contents: read
concurrency:
  group: infra-${{ github.ref }}
  cancel-in-progress: true
jobs:
  validate:            # no AWS credentials needed
    steps:
      - checkout; read infra/.terraform-version; hashicorp/setup-terraform@v3
      - terraform fmt -check -recursive infra
      - for each dir in infra/bootstrap, infra/envs/dev, infra/modules/*:
          terraform -chdir=$dir init -backend=false -input=false && terraform -chdir=$dir validate
  plan:
    needs: validate
    if: vars.AWS_PLAN_ROLE_ARN != '' && github.event.pull_request.head.repo.full_name == github.repository
    permissions:
      contents: read
      id-token: write        # lets the job request a GitHub OIDC token
      pull-requests: write   # lets the job comment on the PR
    steps:
      - checkout; setup-terraform (terraform_wrapper: false)
      - aws-actions/configure-aws-credentials@v4 with role-to-assume: ${{ vars.AWS_PLAN_ROLE_ARN }}, aws-region: ${{ vars.AWS_REGION }}
      - terraform -chdir=infra/envs/dev init -input=false -backend-config="bucket=${{ vars.TF_STATE_BUCKET }}"
      - terraform -chdir=infra/envs/dev plan -input=false -no-color -lock-timeout=60s  (tee to plan.txt; capture exit code; don't fail yet)
      - actions/github-script@v7: find a comment containing the marker <!-- aid20-infra-plan:dev -->,
        update it or create it; body = status + plan in a collapsible <details> code block,
        truncated to stay under GitHub's 65 536-char comment limit (with a note pointing to the job log)
      - fail the job if plan failed
  plan-skipped:
    if: vars.AWS_PLAN_ROLE_ARN == ''
    steps: echo "::notice::AWS_PLAN_ROLE_ARN not set; skipping plan (see infra/README.md)"
```
- **Repository variables** (Settings → Secrets and variables → Actions → *Variables*; not secrets, since none of these are sensitive): `AWS_PLAN_ROLE_ARN`, `AWS_REGION`, `TF_STATE_BUCKET`. The owner sets them after applying `envs/dev` (task 13).
- `bootstrap` is validated but never planned in CI: its state is on the owner's laptop.
- `plan` uses the lock (doesn't pass `-lock=false`), so a CI plan can't race a local apply.
- Fork PRs can't get OIDC tokens; the `head.repo` condition skips them cleanly.
- **No apply or destroy anywhere** (R11.7).

### 5.7 Teaching comments (R13.2)
Per `infra/AGENTS.md`, the first occurrence of each concept gets a short "what and why" comment. Concepts introduced in M0, and where each is first explained:

| Concept | First explained in |
|---|---|
| `terraform` block, `required_version`, `required_providers`, lock file | `bootstrap/versions.tf` |
| provider, `default_tags` | `bootstrap/main.tf` |
| local state (absence of a backend) | `bootstrap/versions.tf` |
| data source (`aws_caller_identity`) | `bootstrap/main.tf` |
| resource, references between resources | `bootstrap/main.tf` |
| `lifecycle { prevent_destroy }` | `bootstrap/main.tf` |
| `aws_iam_policy_document` (policy as HCL) | `bootstrap/main.tf` (bucket policy) |
| variable, `.tfvars`, `sensitive` | `bootstrap/variables.tf` |
| output | `bootstrap/outputs.tf` |
| `locals` | `envs/dev/main.tf` |
| backend, partial backend config, `use_lockfile` | `envs/dev/backend.tf` |
| module, module inputs/outputs | `envs/dev/main.tf` + `modules/github-oidc/README.md` |
| IAM trust policy vs permission policy, OIDC federation | `modules/github-oidc/main.tf` |

## 6. Verification approach
- **JS tasks:** `pnpm check` passes after every task, plus a deliberate-failure check where relevant (e.g. add `process.env` to engine → typecheck fails; revert).
- **Terraform tasks:** `terraform fmt -check -recursive infra` and `terraform validate` (with `init -backend=false`) pass. Plans and applies are run by the owner; each Terraform task ends with exact commands and what to look for in the plan.
- **Workflow tasks:** verified on a real PR once the repo is on GitHub (see Q1).

---

## Open questions and assumptions

**Decided** items record the owner's answer (2026-11-30, remaining proposals accepted 2026-12-04).

- **Q1. Git and GitHub.** **Decided:** GitHub repo `boxfish-dev/aid20` exists (empty). The agent ran `git init` (branch `main`, remote `origin`). No commits until the owner asks; the initial commit/PR happens when the owner is ready.
- **Q2. Names.** **Decided (2026-12-04): proposal accepted.** State bucket `aid20-tfstate-<account-id>` (account ID for global uniqueness; it's cross-environment, so it doesn't follow `aid20-<env>-<thing>`), tagged `env = "shared"`. OK?
- **Q3. Region and repo name as variables.** **Decided:** `aws_region` defaults to `us-west-2`; `github_repository` defaults to `"boxfish-dev/aid20"` in `envs/dev/variables.tf` (not secret; local and CI plans use the same value with no tfvars file in CI).
- **Q4. Bootstrap state.** **Decided (2026-12-04): proposal accepted.** Spec says local state, applied once. Assumption: it stays local and you back up `infra/bootstrap/terraform.tfstate` somewhere safe. Optional later improvement: migrate it into the bucket under `bootstrap/terraform.tfstate`. Not planned for M0.
- **Q5. Existing OIDC provider.** **Decided:** the account has no IAM identity providers (owner checked the console, 2026-11-30), so the module creates the GitHub OIDC provider as designed in §5.5.
- **Q6. `pnpm dev`.** **Decided and done:** removed from the Commands section of `AGENTS.md`, with a note that it comes back with the web app in M2.
- **Q7. CI plan scope.** **Decided (2026-12-04): proposal accepted.** The plan role trusts only `pull_request` workflows. Plans on push to `main` (drift detection) would need an extra `sub` value. Proposal: PRs only for now.
- **Q8. Engine purity lint.** **Decided (2026-12-04): proposal accepted.** In M0, Biome blocks `Date`, `node:*` imports and `@aws-sdk/*` in the engine, and the typecheck blocks Node/DOM globals. `Math.random` isn't covered. Proposal: defer a guard for it (a small test that scans engine source, or a Biome plugin) to M1, when the engine has code. Say if you'd rather have it in M0.
- **Q9. Action pinning.** **Decided (2026-12-04): proposal accepted.** Actions pinned to major tags (`@v4`). SHA pinning is more secure against tag hijacking but noisier. Proposal: major tags for now, from GitHub/HashiCorp/AWS/pnpm only.
- **Q10. Budget.** **Decided:** `monthly_budget_usd = 10`, alerts at 80 % actual and 100 % forecast; email set in `terraform.tfvars`. It's an alert, not a spending cap. Expected M0–M3 spend is well under $10. Revisit at the start of M4, when Bedrock Converse calls from chat development become the main cost.
- **Q11. Terraform locally.** **Resolved (2026-12-04):** Terraform and tfenv are installed in `~/.local/bin`, visible to the agent. Original note: not installed yet. VS Code runs as a **Flatpak**, so the agent's shell can't see binaries in the host's `/usr/bin` (where apt installs them). **Recommendation:** install Terraform into `~/.local/bin` (via tfenv or the plain release binary), which is visible both in a host terminal and inside the VS Code sandbox. `infra/.terraform-version` pins the version for tfenv and CI. Until it's installed, CI's `validate` job is the only Terraform check.
- **Q12. Tool versions.** **Decided:** pnpm started at `11.7.0` (the installed version) and was upgraded to `12.26.0` on 2026-12-04 at the owner's request; none of pnpm 12's breaking changes apply to this repo. Node started at 22 and was upgraded to 26 LTS on 2026-12-04 (ADR 0014). TypeScript, Biome and Vitest: latest stable at task time, pinned exactly.
- **Q13. AGENTS.md nested list.** **Decided and done:** root `AGENTS.md` now lists `infra/AGENTS.md` and `packages/engine/AGENTS.md` under "Read before working". Task 16 still adds the full Commands section and the `infra/AGENTS.md` rule about extending the CI plan role's read policy.
