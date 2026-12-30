---
description: Use when the doc links or canvas layout have grown stale, to prune dead links, judge new ones and lay the docs out again, each after the human's review.
disable-model-invocation: true
argument-hint: "[files or folders]"
---

# /dplex-reweave

Reweave and relayout the docs in `$ARGUMENTS` (default: every doc). Use `--format human` on output you read yourself. There are two stops where the human decides; never write past them without a yes.

## Steps

1. Clean up: `dplex check --fix --dry-run --repair node-links,nodes`. If it lists changes (links to docs, sections or code that no longer exist), list them in one line each, run it again without `--dry-run`, and say what it did. Done when nothing is left to repair.
2. Candidates: `mkdir -p .deplexium/work && dplex weave $ARGUMENTS --max-pairs 60 --format json > .deplexium/work/weave-items.json`. If it says no unlinked sections look related enough, go to step 5. Done when the file exists.
3. Judge, as in `/dplex-weave` step 2: link only when one section depends on, specifies, implements or decides something the other relies on; most pairs get no link. Write `.deplexium/work/weave-answers.json` as `{"links": [{"from": "<key>", "to": "<key>", "why": "<a few words>"}]}`. Done when every pair is decided.
   - Full reweave asked: also `dplex weave $ARGUMENTS --review --format json > .deplexium/work/weave-review.json`, and add the links that no longer hold as `"unlink": [{"from": "<target>", "to": "<target>"}]`, copying both ends from its `targets` (or their keys). A link may end in code (shown with its `symbol` and lines): judge it by the same bar.
   - Then: `dplex weave $ARGUMENTS --max-pairs 60 --answers .deplexium/work/weave-answers.json --plan .deplexium/plans/reweave.json`.
   - Note, do not fix: sections that say the same thing in two places, and claims the code or another doc contradicts.
4. **Stop 1, links.** Show the staged links as a table (from, to, why), how many pairs you rejected, and your notes. Ask: apply all, some, or none. To drop links, edit the answers file and rerun the `--answers` command into a fresh plan. On yes: `dplex apply .deplexium/plans/reweave.json`, then `dplex check`. Done when applied or declined.
5. Layout preview: `dplex layout --mode fresh` (layers by folder; keep any other `--layers` the human uses). It prints before and after: mean link gap, mean seen gap, crossings, overlaps and area. Done when you have the numbers.
6. **Stop 2, layout.** Show the numbers and how many docs would move. If the mean link gap does not drop and nothing overlaps now, recommend skipping. On yes: `dplex layout --mode fresh --write`, then `dplex layout --check`. Done when it says the layout is clean, or the human said no.
7. Finish: `dplex check` and `dplex audit`. Do not commit unless asked. Done when both are clean.

## Report

Links pruned, added and rejected; layout numbers before and after; your notes from step 3.

Layout rules are in the project format doc (layout rules). The hard rule, enforced by `dplex layout --check`: with every layer squashed into one, no doc lies under another.

<!-- installed by `dplex init --agents`; refresh with `dplex init --agents --update` -->
