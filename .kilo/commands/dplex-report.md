---
description: Use to inspect the project's Simplicity Score (Locality, Focus, File Size) and refactor the worst-scoring things, files, or areas to improve it.
disable-model-invocation: true
argument-hint: "[row # | --area <name> | --sort score|files|dirs]"
---

# /dplex-report

Read the project's Simplicity Score (`0-100`, 100 = cleanest) and help improve the architecture.

## Steps

1. Run `dplex report --format json $ARGUMENTS` for a quick paged overview, or `dplex report --raw` when you need the complete, unpaged dataset (every thing, file, standalone file, largest file, area, exact bit metrics, hops, line gaps, and full file/place lists) for deep project-wide analysis.
   - Check `project.simplicity` and its three levers: `locality` (related code within each layer lives together), `focus` (each file does one job, 1-3 things = 100), and `file_size` (healthy 50-350 line range, penalizing both monoliths and micro-sharding). Also check `project.map_health` and `project.cross_layer_pct`.
   - Note `project.weakest` and the lowest-scoring entries in `things`, `files`, `largest_files`, `standalone_files`, and `areas`.
2. Inspect the top target(s) in full detail: `dplex report <N> --format json` (or `dplex report --id <id> --format json`). Read the linked line ranges directly before proposing changes.
3. Propose concrete, behaviour-preserving refactorings aimed at each item's `weakest` lever (or `dplex report ignore <target> --reason "..."` for intentional registries/contracts):
   - Low `locality`: colocate tightly coupled files within the same layer into one feature folder or consolidate duplicated rules.
   - Low `focus`: split a shared god file so each file owns one clear responsibility.
   - Low `file_size`: break an oversized file (>350 lines) into focused modules (~150-350 lines each).
   - `sharded`: merge tiny micro-files back into cohesive modules (~80-350 lines each).
4. Ask the human which refactoring(s) to apply. After making approved edits and running tests, run `dplex map upkeep` (if mapped) and `dplex report --format json` to report the before/after Simplicity Score.

## Report

Show the project Simplicity Score (`simplicity`, `locality`, `focus`, `file_size`, `map_health`), the worst target(s) inspected with `path:lines`, and the concrete refactoring options (or before/after score delta if changes were applied).

<!-- installed by `dplex init --agents`; refresh with `dplex init --agents --update` -->
