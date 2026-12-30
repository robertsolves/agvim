---
name: dplex-weave-as-you-go
description: Link what a task changed, in a project that uses Deplexium (`dplex`). Use only when the person asks to link the changes. Not for linking a whole existing project at once - use /dplex-weave, /dplex-suggest or /dplex-weave-code for that.
disable-model-invocation: true
---

# Weave as you go

The person asked you to link what a task changed: do it while you still know why. `dplex weave --changed` finds the candidates; you decide. Skip it for formatting, a typo or a rename (nodes keep their ids through renames and moves). The `deplexium` skill explains nodes and `dplex`.

**The bar for a link:** a reader at one place needs the other **and** would not find it by an import, a call or a search for the name. Good: code and the doc section that specifies it, a rule kept in two languages, the writer and reader of one format, a plan item and its spec, a bug and the section it breaks. Never: a caller and what it calls, two places that only share words. Zero links is fine, and so is ending with fewer: a link that no longer holds misleads everyone after you, so take it out. At most about three outgoing links per section, and a few per code file.

## Steps

1. Candidates: `mkdir -p .deplexium/work && dplex weave --changed --max-pairs 20 --format json > .deplexium/work/weave-items.json`. It reads from Git which doc sections and which functions, types and constants you changed since the last commit. If you committed during the task, add `--since <the commit before your first>`. Done when the file exists. If it says nothing changed or nothing looks related, go to step 2 with no pairs.
2. Decide. Each place appears once under a key (code as `path#symbol`); `links` lists the links your changes have already, `pairs` the candidates, both by key. `"changed"`: both changed in this task. `"text"`: a link you wrote in the prose. No mark: alike words only. Done when every link and every pair is decided.
   - The links first. Drop one your change made wrong, or that an import, a call or a search shows anyway.
   - Keep the pairs that meet the bar, from the place whose reader needs the other; link code to the most specific section, never an overview.
   - Add what the candidates miss and you know belongs together: the section you read for the task, or a second place in code that must change with the first (a mirrored rule, the other side of a format, a fixture). Name an end as `path#Heading` or `path#symbol`. Two pieces of code in one language are never offered, so name those yourself.
3. Write `.deplexium/work/weave-answers.json` as `{"links": [{"from": "<key>", "to": "<key>", "why": "<a few words>"}]}`. Links to drop go in `"unlink": [{"from": "<key>", "to": "<key>", "why": "<a few words>"}]`; a node left with no link goes with its last one. Nothing to link or unlink: go to the report.
4. `dplex weave --answers .deplexium/work/weave-answers.json --format human` stages a plan and writes nothing. It prints each answer it rejected with the reason. Done when it prints the plan path.
5. Five links or fewer: `dplex apply <plan>`. More: show the human `dplex apply <plan> --preview --format human` and apply after they agree.
6. Check: `dplex check --format human`. Done when no finding comes from your links.

One link works both ways. Undo one with `dplex node unlink <a> <b>`.

## Report

In your final message, one line per link added or removed (`a -> b: why`), or "No new links."

<!-- installed by `dplex init --agents`; refresh with `dplex init --agents --update` -->
