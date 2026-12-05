# M0 Foundation: tasks

Status: **approved by owner (2026-12-04).** Implementation proceeds task by task.

Rules for every task:
- One task at a time. Check it off here in the same change.
- `pnpm check` passes after every task (from task 4 on; tasks 1–3 run what exists so far).
- Terraform tasks: agents run only `fmt`, `validate` and `init -backend=false`. **The owner runs `plan`/`apply`.** Tasks marked 🧑 end with exact commands for the owner and what to look for in the plan.
- Each task's report says what changed and how to verify it.

Legend: 🧑 = needs an owner action (apply, GitHub settings, or a PR) before it can be called done.

---

## Workspace and tooling

- [x] **1. Repo hygiene and root package.json**
  `.gitignore`, `.editorconfig`, `.node-version`, `pnpm-workspace.yaml`, root `package.json` (name, `packageManager`, `engines`, empty scripts), `pnpm install` produces `pnpm-lock.yaml`. (`git init` already done during spec review.)
  *Verify:* `pnpm install --frozen-lockfile` succeeds; `git check-ignore` confirms `.env`, `x.tfstate`, `x.tfvars`, `backend.hcl`, `x.pdf` are ignored and `x.tfvars.example`, `.terraform.lock.hcl` are not.
  *Satisfies:* R1.5, R1.6, R12.1, R12.2

- [x] **2. TypeScript config and package skeletons**
  `tsconfig.base.json`, root solution `tsconfig.json`, seven packages each with `package.json`, `tsconfig.json`, `src/index.ts`; internal `workspace:*` deps per the design table; `typescript` + `@types/node` dev deps; `typecheck` scripts.
  *Verify:* `pnpm typecheck` passes; adding `process.env.X` to `packages/engine/src/index.ts` makes it fail (then revert); adding it to `packages/kb` doesn't.
  *Satisfies:* R1.1–R1.4, R2.1–R2.4

- [x] **3. Biome**
  `biome.json` with formatter, recommended rules, VCS integration, and the `packages/engine` override (`Date`, `node:*`, `@aws-sdk/*`); `lint` and `format` scripts.
  *Verify:* `pnpm lint` passes; a `new Date()` in engine source fails lint, the same line in `packages/kb` doesn't.
  *Satisfies:* R3.1–R3.4

- [x] **4. Vitest and `pnpm check`**
  Root `vitest.config.ts` with projects, one smoke test per package, `test` and `check` scripts.
  *Verify:* `pnpm test` reports 7 passing tests across 7 projects; `pnpm check` passes; breaking one assertion makes `pnpm check` exit non-zero.
  *Satisfies:* R4.1–R4.3, R5.1

## Code CI

- [x] **5. `ci.yml`** 🧑
  Workflow per design §4.
  *Verify:* locally, `pnpm check` passes. On GitHub: a PR shows the `ci / check` job green; a push to `main` runs it too.
  *Satisfies:* R5.2, R6.1–R6.5

## Terraform bootstrap

- [x] **6. Infra groundwork**
  `infra/.terraform-version`, `infra/README.md` skeleton (install Terraform, AWS profile, order of operations; later sections filled in by tasks 9, 10, 13).
  *Verify:* README instructions read in order; `terraform version` matches `.terraform-version` on the owner's machine.
  *Satisfies:* R11.8, R13.3 (partial)

- [x] **7. Bootstrap: versions, provider, variables, outputs skeleton**
  `bootstrap/versions.tf`, provider with `default_tags`, `aws_caller_identity`, `variables.tf`, `outputs.tf`, `terraform.tfvars.example`, `README.md`; generate and commit `.terraform.lock.hcl` (`terraform providers lock` for linux_amd64 + the owner's platform). Teaching comments for each concept.
  *Verify:* `terraform fmt -check -recursive infra`; `terraform -chdir=infra/bootstrap init -backend=false && terraform -chdir=infra/bootstrap validate`.
  *Satisfies:* R7.1, R7.7, R12.2, R13.2

- [x] **8. Bootstrap: state bucket**
  Bucket, versioning, SSE, public access block, ownership controls, TLS-only bucket policy, lifecycle rule, `prevent_destroy`; outputs `state_bucket_name`, `state_bucket_arn`, `aws_region`.
  *Verify:* fmt + validate as in task 7.
  *Satisfies:* R7.2–R7.6

- [ ] **9. Bootstrap: budget alert, then owner applies** 🧑
  `aws_budgets_budget` with two notifications; README section "Apply bootstrap".
  *Verify:* fmt + validate. **Owner:** copy `terraform.tfvars.example` → `terraform.tfvars`, set the email, then follow `infra/README.md` §3 (`init`, `plan -out`, checklist, `apply`, back up the state file). Budgets emails the address directly; there is no subscription to confirm.
  *Satisfies:* R8.1–R8.4

## `envs/dev` backend

- [ ] **10. `envs/dev`: backend, provider, data sources** 🧑
  `versions.tf`, `backend.tf` (partial config, `use_lockfile`), `backend.hcl.example`, provider with `default_tags`, `aws_caller_identity` + `aws_region`, `locals`, outputs `account_id` and `region`, lock file; README section "Initialise envs/dev".
  *Verify:* fmt; `init -backend=false` + validate. **Owner:** create `backend.hcl` from the example with the bootstrap output, `terraform init -backend-config=backend.hcl`, `plan` shows **No changes** plus the two outputs, `apply` (writes the first state object). Check `dev/terraform.tfstate` exists in the bucket.
  *Satisfies:* R9.1–R9.6

## OIDC module

- [ ] **11. `modules/github-oidc`**
  OIDC provider, `ci-plan` role with PR-only trust policy, inline policy (state read, lock file, `GetCallerIdentity`, IAM reads scoped to `aid20-dev-*`), outputs, `README.md` with inputs/outputs. Teaching comments on trust vs. permission policies and OIDC.
  *Verify:* fmt; `init -backend=false` + validate in the module directory. Review: no `*` action, no `Resource = "*"` except `sts:GetCallerIdentity`.
  *Satisfies:* R10.1–R10.6

- [ ] **12. Wire the module into `envs/dev`**
  `module "github_oidc"` with inputs, `github_repository` variable (default or tfvars per Q3), output `ci_plan_role_arn`.
  *Verify:* fmt; `init -backend=false` + validate for `envs/dev`.
  *Satisfies:* R10.7

- [ ] **13. Owner applies OIDC and configures GitHub** 🧑
  README section "Enable CI plans". **Owner:** `terraform plan` in `envs/dev` (expect exactly 3 to add: OIDC provider, role, role policy; 0 to change; 0 to destroy), `apply`, then set repo **variables** `AWS_PLAN_ROLE_ARN`, `AWS_REGION`, `TF_STATE_BUCKET`.
  *Verify:* `aws iam get-role --role-name aid20-dev-ci-plan` returns the role with the expected trust policy.
  *Satisfies:* R10 (applied), exit criterion "owner has applied bootstrap and dev"

## Infra CI

- [ ] **14. `infra.yml`: fmt and validate job** 🧑
  `validate` job and the `plan-skipped` notice job, per design §5.6.
  *Verify:* a PR touching `infra/` runs `infra / validate` green; a deliberately mis-formatted `.tf` file fails it.
  *Satisfies:* R11.1–R11.3, R11.6–R11.8

- [ ] **15. `infra.yml`: plan job with PR comment** 🧑
  `plan` job with OIDC credentials, partial backend init, plan, comment create-or-update with marker and truncation.
  *Verify:* on an infra PR the plan comment appears ("No changes"); pushing another commit updates the same comment instead of adding one.
  *Satisfies:* R11.4, R11.5, exit criterion "PR plans appear on infra PRs"

## Docs

- [ ] **16. Update AGENTS.md and close out M0**
  Root `AGENTS.md`: Commands section with the real commands (nested-file list and `pnpm dev` removal already done during spec review, Q6/Q13). `infra/AGENTS.md`: rule that new resources must extend the CI plan role's read policy, plus the Terraform commands. Re-check the exit criteria and note results here.
  *Verify:* every command listed in `AGENTS.md` runs; `pnpm check` passes.
  *Satisfies:* R13.1, R13.3

---

## Exit checklist
- [ ] `pnpm check` green locally
- [ ] `ci / check` green on GitHub
- [ ] Owner applied `infra/bootstrap`
- [ ] Owner applied `infra/envs/dev` (including OIDC)
- [ ] Plan comment appears on an infra PR
