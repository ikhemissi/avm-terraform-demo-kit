# AGENTS.md — Azure Verified Modules with Terraform: from AVM to company modules in private repositories

This repository is a **private demo kit**: it shows customers how to use Azure Verified Modules and company modules in private repositories, and holds the content of two demo repositories (`modules-repo/`, `app-repo/`) that `scripts/demo-repos.sh` publishes. Read [README.md](README.md) first.

## How the kit is kept

- **The README is the product:** keep its order (header, why, what it shows, how it works, what runs where, quick start, daily use, design notes, tech stack, documentation, versions and preview notes, clean up, cost) and keep it true: it states only what [the verification table](docs/verification.md) shows, or says "expected" and why.
- **Decisions:** every design choice a reader could question gets a numbered line in [docs/DECISIONS.md](docs/DECISIONS.md) (date, decision, why). A decision that changes is superseded by a new line, not rewritten.
- **Verification:** every claim is checked and recorded in [docs/verification.md](docs/verification.md) (what, how, result with its date and the versions involved), including the measured cost.
- **Diagrams** (Mermaid in the README): arrows go from the caller to what it calls.
- **Demo:** [docs/DEMO-RUNBOOK.md](docs/DEMO-RUNBOOK.md) is the step-by-step script for showing the kit, written for someone else to run. A change to `modules-repo/` or `app-repo/` updates the runbook and, for act 4, `modules-repo/demo-changes/` (the patch must still apply).
- **Ask before deciding** when a choice changes what the demo shows; propose a default.
- **Report as you go:** end every turn that did work with four lines: *done* (finished and verified), *running* (background work, with its time limit), *next* (with an estimate) and *needs you* (a decision, a sign-in, a page that could not be read) or nothing. Give every background command and helper a time limit; when one runs over, stop it and say so.
- **Grounded claims:** link the source of every product fact (feature, region, limit, version); mark what was not checked as an assumption.

## Rules

- **Private, but shown on screen and shareable.** Never commit secrets, keys, tokens, tenant or subscription IDs, e-mail addresses or real user data; tenant-specific values (tags, IDs) go to the azd environment, never to files. Use your own Entra identity and managed identities; local settings go to `.env` (git-ignored).
- **Neutral wording:** describe products factually, with dates and versions; no verdicts, no "production-ready", no claims the repository does not show.
- **Fictional scenario and data** only: the company is Contoso (prefix `cto`); never a real customer's or employer's name. Screenshots taken in one session and cleaned of identities.
- **Commits:** conventional commits (`feat: …`, `fix(infra): …`, `docs: …`), ending with the trailer `Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>`.
- **CI** (`.github/workflows/ci.yml`) stays green on every pull request; each job can be run locally with the commands it shows.

## Demo repositories

- `modules-repo/` and `app-repo/` are the *content* of `contoso-terraform-modules` and `contoso-app-billing`; change them here, commit, then `scripts/demo-repos.sh publish` (or `reset`) carries them over. `.demo/` holds the working clones (git-ignored).
- Company modules keep AVM's interfaces, pin exact AVM versions, set `enable_telemetry = false`, and validate their inputs; each has offline tests (`terraform test`, mocked providers). Check: `terraform init -backend=false && terraform validate && terraform test` in each `modules-repo/modules/*`.
- The application repository's placeholder `__GITHUB_OWNER__` is replaced by `scripts/demo-repos.sh`.

## Infrastructure

- **One Terraform root** (`infra/`, one state), one file per part of the architecture. The files from shared building blocks (`key-vault.tf`, `monitoring.tf`, `main.tf`, `providers.tf`, …), the modules in `infra/modules/` and the hook steps in `infra/hooks/<event>/` stay as they are, so that their improvements can be merged in later. Put the kit's own resources in a new file of `infra/` (calling a module of `infra/modules/` where one fits), its settings as variables mapped in `infra/main.tfvars.json`, its outputs as azd values, and its steps in `infra/hooks/<event>/NN-<name>.sh`.
- **Before every `azd provision`:** `azd provision --preview` (one plan for the whole root) and read it: only expected adds and changes, no unexpected destroy. Module tests: `terraform init -backend=false && terraform test` in `infra/modules/<module>`.

## Code humans can maintain

Everything here must be maintainable by human developers, whoever (or whatever) wrote it. A developer new to the project understands a module in minutes and changes it with confidence.

- **Simple and explicit over clever:** no metaprogramming, hidden magic or generic frameworks; an abstraction only when a second real use exists.
- **One role per unit:** a module states its role in one or two lines at the top; a function does one thing and fits on a screen (about 40 lines), otherwise split it into named steps.
- **Names carry meaning:** domain words, full words, booleans that read as questions; no single letters except short loop indices.
- **Flat control flow:** early returns, named intermediate values, no dense one-liners or formatter opt-outs.
- **Comments explain why** (the decision, the constraint, a link to the design or ADR), never what the code already says.
- **Consistency beats preference:** follow the patterns already in the repository before introducing a new one.
- **Few dependencies:** ask before adding one; prefer the standard library and what is already used.
- **Tests read as documentation:** named after the behaviour or spec scenario they check; arrange, act, assert.
- **Read your diff as a reviewer before calling a change done;** if a piece cannot be explained simply, rewrite it.

## Known pitfalls

If `.fast-start/pitfalls.md` exists (local only, git-ignored: never commit, copy or quote it), read it before changing
infrastructure or services: it lists pitfalls known for this kind of project.

- `azd provision` run as a background job failed at once with `AzureCLICredential: signal: killed`; in a foreground terminal it works. Run azd in the foreground.
Add a pitfall here every time something bites you, in one line: the symptom, then what to do.
