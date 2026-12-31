# Notebook flow: brief for every builder

One builder per change, each in its own worktree `/home/forge/.cache/tillandsias-project/worktrees/<name>` on branch `work/nf-<name>`, all from `0a9a26d` (wave 0). The orchestrator merges into `work/notebook-flow`.

**Read:** your change's `proposal.md`, `design.md`, `specs/` and `tasks.md` in `openspec/changes/`; D11, D12, "Choices made in wave 0" and "Build plan" in `nf-practice-page/design.md`; the parts of `plan/notebook-flow.md` about your change. The design decides; where it cannot work, take the nearest thing that serves the owner's wish, change the design text in the same commit and report it.

**Work only in your worktree**, with absolute paths. `/home/forge/src/escriba` is the shared checkout: never write there. Edit only files your change owns, and the seams it is named for. If you must touch another change's file, keep it to a few lines and report it.

## Ownership settled after wave 0

- `toneFeedback` is in `lib/app/practice_controller.dart`. ink-and-bling adds the levels; pace-and-hands adds one branch for the amber verdict.
- `lib/app/services.dart`: pace-and-hands adds `modelStyle`; opening fills `openLeaf` and `saveOpenLeaf`.
- `lib/ink/render/ink_painters.dart` belongs to practice-page; hint-breathing may add the fading of dropped strokes there, as a separate painter or an optional parameter.
- `pubspec.yaml`: asset lines only, under your change's comment line.

## Quality

- An idle page draws no frames. No animation runs without an end. Reduced motion is respected.
- Tests with the code, for behaviour and not for wording. An old test that the design makes wrong is rewritten, never deleted to get green.
- Look at your work: render screenshots with the app's fonts (`tool/ux_shots/` shows how) on iPad landscape, iPad portrait and phone, look at them, and fix what is ugly or cramped. The owner cares about beauty and tests on an iPad with a Pencil.
- Text in English is plain and short. No em dashes.

## Commands

- Flutter works inside your worktree: `flutter analyze`, `flutter test --no-pub <files>`. While working, run only the tests that concern you.
- Before you finish, run the whole suite once, through the host queue (`mcp__host-browser__queue_submit`, then `watch_wait`; load both with ToolSearch), as two jobs submitted together, class `build`, idempotent: `["bash","-c","cd <worktree> && flutter test --no-pub test/app"]`, and the same with every other entry of `test/`. Nine builders share this computer: start nothing heavy outside the queue.
- Ask the Local Experts (`mcp__forge-plan__experts_retrieve`) before reading whole files. They know the shared checkout, not your changes.
- A shell command that reads or writes docs, specs or plan files is refused unless it ends with `# no-tool: <reason>`.
- Lua, Rust or Go for tools. Never `pkill -f`.

## Commit

To your branch, in sensible steps, naming files, ticking tasks. Messages end with:

    Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
    Claude-Session: https://claude.ai/code/session_01ALj27NZzLmpXpAgNAGRovY

Never push, merge or rebase.

## Report

Under 250 words: the last commit; tasks done and not done, and why; the result of the last analyze and full suite as it really was; files touched outside your own; what a merge must watch for; what only an iPad can show.
