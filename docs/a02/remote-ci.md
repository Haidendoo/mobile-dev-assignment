# Remote CI follow-up

Source and demo handoff are pushed on `feat/campaign-score-backend`; main was
not merged or rewritten. The first observed run was
https://github.com/Haidendoo/mobile-dev-assignment/actions/runs/47144249423
at commit 84a94f2. Checkout, Java and Flutter setup passed. Android setup failed
before dependency/test/build steps: `Failed to find package 'tools'`.

The workflow now explicitly requests platform-tools, Android 36, Build-Tools 36
and NDK 28.2.13676358 instead of the removed tools package. Tests use one worker.
This CI-only correction does not change the installed APK. Local formatting,
analysis, 130 tests, exact clean-source build and signed S21+ installation passed.
The corrected remote run **passed** at commit d2f1fb3:
https://github.com/Haidendoo/mobile-dev-assignment/actions/runs/47144843511
Analysis, formatting, tests and Android build completed successfully. This run
uses the workflow debug arm64 build; the signed hosted release has separate
local clean-source and S21+ evidence.
