# Pause menu refinement — 0.5.3

Approved UI change: clearer Resume/Restart controls, recorded as A02-041.
Campaign, Daily and Challenge now share `GameMenuPanel` with the current forest
palette and bundled fonts. UI callbacks retain the existing ViewModel behavior.

- Gold full-width primary action: Resume, Retry save or result verification.
- Restart and Home/Menu/Back separated into large outlined buttons with icons.
- Minimum56dp button height;10dp gaps; an odd final action fills its row.
- Level/mode, steps and active time are grouped above the actions.
- Dimmed blocking backdrop; underlying gameplay controls excluded from accessibility.
- Scrollable panel for small landscape screens and enlarged text.
- Daily shows Load today/Retry when offline, archived or recovering an error.
- Restart still requires confirmation; no map, save, timer or backend contract change.

Verification:140 full-suite tests passed.31 focused layout/touch/navigation tests
passed after the background-semantics adjustment, covering all three play modes,
640×360 and853×384 sizes and enlarged text where specified by the existing suites.
Flutter analysis clean. Initial S21+ Campaign review showed all three actions with the original3-step /
00:04 save. The final refinement hides redundant normal-Daily status and reduces
padding so its leaderboard action also fits.19 further focused tests passed.
Final screenshot review follows the rebuilt candidate.

The first remote CI attempt failed during Android NDK download (corrupt ZIP)
before app checks ran; local release and tests passed. The refined commit
triggers another CI run.
