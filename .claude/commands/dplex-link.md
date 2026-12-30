---
description: Use when you know some places in the code and docs belong together, to link them with Deplexium nodes, staged for the human to review.
disable-model-invocation: true
argument-hint: "<what belongs together, in words> [files or folders to look in]"
---

# /dplex-link

Link the places that belong together: `$ARGUMENTS`. Use `dplex` for every step; never type node comments or UUIDs. If `dplex` is not on PATH, stop and say so.

## Steps

1. Find the places: search with your own tools, then `dplex node scan <files> --format human` for exact lines, existing nodes and their links. Pick whole sections, code blocks, tables, functions or config sections, and include the doc section that states the rule. A few meaningful places beat many small ones. Done when you have the list.
2. Pick one hub, usually that doc section. Stage a link from each other place to it in one plan, `.deplexium/plans/link-<short-name>.json`. Done when every place is staged.
   - `dplex node link <place> <hub> --plan <plan>`, where a place is `path:L`, `path#Heading` (`path#symbol` in code) or a node UUID.
   - For a range of lines: `dplex node wrap <file> --lines A:B --link <hub uuid> --plan <plan>`.
   - Line numbers are those of the files on disk; nothing is written yet. On exit 6 (refused), read the reason, adjust and retry.
3. Show the human `dplex apply <plan> --preview --format human` with one line per place saying why it belongs. Done when they agree or decline.
4. After a yes: `dplex apply <plan>`, then `dplex check --format human`. Done when check is clean.

## Report

The hub's UUID and the output of `dplex node find <uuid> --format human`.

<!-- installed by `dplex init --agents`; refresh with `dplex init --agents --update` -->
