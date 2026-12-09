# Pause menu refinement — 0.5.3

Approved UI change: clearer Resume/Restart controls, recorded as A02-041.
Campaign, Daily and Challenge now share `GameMenuPanel` with the current forest
palette and bundled fonts. UI callbacks retain the existing ViewModel behavior.

- Gold full-width primary action: Resume, Retry save or result verification.
- Restart and Home/Menu/Back separated into large outlined buttons with icons.
- Minimum 56dp button height; 10dp gaps; an odd final action fills its row.
- Level/mode, steps and active time are grouped above the actions.
- Dimmed blocking backdrop; underlying gameplay controls excluded from accessibility.
- Scrollable panel for small landscape screens and enlarged text.
- Daily shows Load today/Retry when offline, archived or recovering an error.
- Restart still requires confirmation; no map, save, timer or backend contract change.

Verification: 140 full-suite tests passed. 31 focused layout/touch/navigation tests
passed after the background-semantics adjustment, covering all three play modes,
640×360 and 853×384 sizes and enlarged text where specified by the existing suites.
Flutter analysis clean. Physical S21+ review passed on the final rebuilt candidate. Campaign kept its
original 3 steps and 00:04. Daily shows Resume, Restart, Menu and its complete
leaderboard button without scrolling at the device’s current text scale; the
last button measures 158px high. Enlarged-text layouts remain scrollable.
The menu is left open on the phone for review.

[Campaign screenshot](s21-pause-053.png) · [Daily screenshot](s21-daily-menu-053.png) ·
[Build/test evidence](pause-053-verification.json).

The first remote CI attempt failed during Android NDK download (corrupt ZIP)
before app checks ran; local release and tests passed. The refined source CI rerun passed all checks, including 140 host tests and an
Android build: [run 48335981811](https://github.com/Haidendoo/mobile-dev-assignment/actions/runs/48335981811).
