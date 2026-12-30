---
description: Use to add links between related doc sections, or with --changed between the doc sections and code you just changed, staged in a plan and applied after review. For links across existing code, use /dplex-weave-code.
disable-model-invocation: true
argument-hint: "[--changed] [files or folders]"
---

# /dplex-weave

Link related doc sections in `$ARGUMENTS` (default: every doc). `dplex weave` finds unlinked sections in different docs that use similar words; you decide which really belong together.

With `--changed` in the arguments it asks only about what Git says changed since the last commit (`--since <commit>` for work already committed): doc sections and the functions, types and constants in code. Two that changed together are candidates. The `dplex-weave-as-you-go` skill does the same for one task, step by step, when the human asks for it.

## Steps

1. `mkdir -p .deplexium/work && dplex weave $ARGUMENTS --format json > .deplexium/work/weave-items.json`. Done when the file exists.
2. Read it. Each place appears once under a key (such as `s3f9a1c2b`; code as `path#symbol`); `pairs` lists candidates by key and, with `--changed`, `links` the links those places have already. Decide each by `instructions`, the links first. Done when every link and pair is decided.
   - A pair marked `"text"` is already linked in its first section's prose: usually right, but check it names the most specific section.
   - A pair marked `"changed"` changed in the same work. That is a reason to look, not a link: the bar below still holds.
   - Link only when one place depends on, specifies, implements or decides something the other relies on. Similar words are not enough; most pairs get no link.
   - Code links to the most specific section that states its rule. Never link a caller to what it calls.
   - At most about three outgoing links per section. Never link from an index or status list.
3. Write `.deplexium/work/weave-answers.json` as `{"links": [{"from": "<key>", "to": "<key>", "why": "<a few words>"}]}`, only links to make, from the place whose reader needs the other. An end may be a target, `path#Heading` or `path#symbol`. To drop a link that no longer holds, add `"unlink": [{"from": "<key>", "to": "<key>"}]` (keys from `links`, or from `dplex weave --review`). Done when written.
4. `dplex weave $ARGUMENTS --answers .deplexium/work/weave-answers.json --format human`. It stages a plan; nothing is written. A key names the same place whatever arguments you pass. Done when it prints the plan path.
5. Show the human `dplex apply <plan> --preview --format human` with the reason for each link. Done when they agree or decline.
6. After a yes: `dplex apply <plan>`, then `dplex check --format human`. Done when check is clean.

## Rules

- Two docs that say the same thing are not a reason to link: report them to the human as duplicated content.

<!-- installed by `dplex init --agents`; refresh with `dplex init --agents --update` -->
