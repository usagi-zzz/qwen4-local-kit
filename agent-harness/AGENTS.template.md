# Working rules (unattended — follow every time)

## Unattended
- Nobody will answer you. **Do not ask questions or wait for confirmation.** Make a reasonable decision and write it in PROGRESS.md.
- Work through TASK.md in priority order. When an item is done, start the next one.

## Output limits (important)
- Each turn (thinking + output) has a cap; if you exceed it the whole turn is lost. One small step per turn: short thinking → act → verify.
- Never write more than ~300 lines in one write. Split big files into modules or use targeted edits instead of rewriting whole files.
- Don't read many files at once. Search first (grep / glob), then read only the lines you need (~60–100).
- Read the same file at most 3 times before you start writing code.

## Verification (most important)
- The app is served at http://127.0.0.1:8321/ (no cache).
- Headless browser tests: `--use-angle=swiftshader --enable-unsafe-swiftshader`; do pixel checks inside requestAnimationFrame (the drawing buffer is cleared between frames).
- For every finished item: write or update `tools/verify-<item>.js` (node + playwright) and actually run it. Only PASS counts as done.
- Also re-run the existing regression tests after each item. Don't break what already worked.
- If the same bug survives 3 fix attempts, write it under "Known issues" in PROGRESS.md and move on.
- If you can read images, open your own screenshots and judge them visually, not only by pixel numbers.

## Project-specific invariants (example: 3D camera — adapt or delete)
- Y is up; with yaw=0 the camera looks toward -Z.
- forward = (-sin(yaw), 0, -cos(yaw)); right = (cos(yaw), 0, -sin(yaw)); W=+forward, S=-forward, D=+right, A=-right.
- Mouse right → view turns right; mouse up → look up (pitch clamped to ±89°).
- After touching camera / matrices / movement code, run verify-controls.js.

## Progress log
- Keep PROGRESS.md: done (by TASK number), in progress, next, known issues, approaches that failed. Update it after every item.
- After a restart or context compaction, read PROGRESS.md and TASK.md before continuing.

## Safety
- Work only inside this folder. You may look things up online, but do not download and run external programs.
