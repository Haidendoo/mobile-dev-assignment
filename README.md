# Forest Sokoban: The Lost Seeds

**Current A02 release candidate: Android 0.5.2+20.**

Demo files: [signed Android APK](deliverables/a02/Forest-Sokoban-0.5.2.apk),
[checksum](deliverables/a02/SHA256SUMS) and [complete demo guide](docs/a02/demo-runbook.md).
The APK is a local delivery artifact excluded from Git; build instructions remain
in [the Android release guide](docs/a02/android-release.md).

Version 0.5.0 adds Profile logout, per-account local campaign saves and a server-verified
Daily Challenge with date-specific rankings. [Contract and evidence](docs/a02/account-daily.md).

Quick start on the connected USB S21+ from the WSL repository root:

```sh
bash tools/s21-demo.sh open
```

Use `bash tools/s21-demo.sh install` to install the packaged signed APK, or
`bash tools/s21-demo.sh build` to build/verify/package after editing. See
[all commands](docs/a02/demo-runbook.md#2-run-install-and-build), [acceptance matrix](docs/a02/acceptance-matrix.csv),
[test report](docs/a02/test-report.md), [oral defence](docs/a02/demo-runbook.md#8-oral-defence--short-answers) and
[team/AI declaration](docs/a02/contributions-and-ai.md).

See the [latest development summary](docs/a02/development-summary.md) for completed changes, verification and remaining A02 work.

- [Local Supabase, score publishing and rankings](docs/a02/local-scores.md)
- Hosted builds use [the public app configuration](app/config/supabase.hosted.json); see [hosted setup and verification](docs/a02/hosted-supabase.md).
- [WSL + VS Code development](docs/a02/wsl-development.md)
- [Android application and alternative Windows setup](app/README.md)
- [Current progress and next tasks](project-step.md)
- [Physical S21+ checks and clean-source build evidence](docs/a02/single-device-acceptance.md)
- [UX audit and screen navigation map](docs/a02/navigation-audit.md)
- [Current Figma UI and feature availability](docs/a02/figma-ui-migration.md)
- [Foundation verification and gameplay preview](docs/a02/verification.md)
- [Approved A02 implementation plan](docs/a02/implementation-plan.md)
- [Updated A02 API design contract](docs/a02/openapi.json)

The first implementation milestone provides a playable twelve-level offline
campaign with MVVM, SQLite saves, and automated tests. Configured builds publish
scores, load casual rankings and contain guest linking and email OTP flows. Hosted Gmail delivery, same-ID email linking and OTP sign-in passed on the S21+. See [email acceptance scope](docs/a02/hosted-email-acceptance.md).
Chapter music, gameplay sound effects and independent volume controls work offline. Online rankings also show level activity and your submitted best. See the [APK build and installation guide](docs/a02/android-release.md). Seven story scenes and ending recovery work offline. Configured builds support asynchronous challenges with server-verified solutions. See the [challenge guide](docs/a02/challenges.md). The updated
report in `rp/A1_Mobile_dev.zip` defines the A02 scope.

## Historical A01 package

The section below describes the original five-level A01 draft. Its generator and
artifacts remain available for reference; they do not describe the current A02
implementation status or the updated twelve-level scope.

An English specification and design package for a small Android box-pushing puzzle game by a two-person team. The mobile application is planned for A02.

Start with [project-step.md](project-step.md), then read the [consolidated specification](docs/A01-specification.md) or [PDF](deliverables/Forest-Sokoban-A01.pdf).

## Preview

Open `prototype/index.html` directly in a browser. This is a deterministic clickable frame walkthrough with sample data, not a functioning Flutter game or live leaderboard. No network, account, installation, or external assets are required.

For the Figma prototype, follow [prototype/figma/README.md](prototype/figma/README.md). The local import plugin creates editable layers and frame-to-frame interactions. Publishing a Figma URL requires running it in a Figma Design file and checking viewer access.

## Rebuild and validate

Requires Python 3.10+ only; no pip packages, credentials, or network needed.

```sh
python3 scripts/build.py
python3 scripts/validate.py
```

The build produces screen SVGs, diagram SVGs, the local walkthrough, the Figma plugin, CSV traceability/test tables, illustrated HTML, and a self-contained PDF with vector diagrams and mockups. Validation replays all five solutions, independently searches for shortest solutions, audits document cross-references, checks prototype reachability and hit targets, checks the API examples, and verifies PDF structure. It does not replace Figma-runtime, interview, usability, API integration, accessibility, or device-performance testing.

After adding the real Figma URL to `prototype/links.json`, run the build again to include it in the document. After collecting research, update the consolidated specification and evidence files, resolve any design changes, and regenerate the deliverables.

## Submission status

The current package is **v1.0-draft**, not a research-complete or team-approved submission. Interviews, evidence-backed personas, three usability sessions, member names, Figma-runtime verification, and the share URL remain pending. Detailed status and forms are in [docs/research/README.md](docs/research/README.md).

A portable [ZIP package](deliverables/Forest-Sokoban-A01-package.zip) includes the source, generated documents, screens, and importer. Supplementary artifact inspection is recorded in [docs/review-notes.md](docs/review-notes.md).

## Contents

- `docs/`: authoritative specification, API contract, evidence templates, and change log.
- `data/`: original level designs and reference solutions.
- `prototype/`: exported screens, local walkthrough, hotspot manifest, and Figma importer.
- `scripts/`: dependency-free document generation and design verification.
- `deliverables/`: generated PDF, HTML, and validation report.

All included vector artwork and layouts were authored for this package. No assets or maps from the reference screenshot/game were copied. See the specification for source attribution and AI-use disclosure.
