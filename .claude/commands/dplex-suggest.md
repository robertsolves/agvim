---
description: Use to link existing code to the doc sections it implements, for given files or folders, staged in a plan and applied after review.
disable-model-invocation: true
argument-hint: "<files or folders>"
---

# /dplex-suggest

Link the code in `$ARGUMENTS` to the doc sections it implements. If no paths were given, ask which. Never run it on the whole repository without asking. `dplex` calls no model: it prepares work items, you decide.

This is for code written before it was linked. For code you just wrote or changed there is the `dplex-weave-as-you-go` skill (`dplex weave --changed`).

## Steps

1. `mkdir -p .deplexium/work && dplex node suggest <paths> --format json > .deplexium/work/suggest-items.json`. Done when the file exists.
2. Read it. Follow its `instructions`: for each item (one code file with numbered lines), decide which line ranges implement which listed doc sections. No links for a file is fine. Done when every item is decided.
3. Write `.deplexium/work/suggest-answers.json` in the shape of `answer_format`, copying each item's `path` and `hash`. Done when written.
4. `dplex node suggest --answers .deplexium/work/suggest-answers.json --format human`. It prints rejected answers with the reason and stages the rest in a plan. Done when it prints the plan path.
5. Show the human `dplex apply <plan> --preview --format human` and summarise the links. Done when they agree or decline.
6. After a yes: `dplex apply <plan>`, then `dplex check --format human`. Done when check is clean.

<!-- installed by `dplex init --agents`; refresh with `dplex init --agents --update` -->
