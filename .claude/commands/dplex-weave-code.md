---
description: Use once on an established codebase with no nodes in code, to link pieces of code that must change together, using a one-off graphify graph to find hidden connections. New code gets links as it is written.
disable-model-invocation: true
argument-hint: "[folder]"
---

# /dplex-weave-code

Link related code in `$ARGUMENTS` (default: the whole project). A node in code (`deplexium:node <uuid> links=<uuid>` above a declaration) ties two pieces of code together when nothing in the code shows it. This command fills them in once for code written before the project used them.

**The bar** (most candidates fail): the two places must change together, and an import, a call or a grep for the name would not lead from one to the other. Good: a rule mirrored in another language, the writer and reader of one file format, code and the fixture, schema or config it must match, an invariant kept in two files. Never: a caller and what it calls, a type and its uses, two things that only look alike.

## Steps

1. `dplex node list <folder> --format human`. If the code already has many nodes, tell the human and stop unless they want more. Done when you know the starting count.
2. Graph, once: if there is no `graphify-out` folder, check `command -v graphify`. Installed: run `graphify update <folder>` (local, no model, no tokens). Not installed: ask the human whether to install it or go on with your own search. Done when the graph exists or the human chose.
3. One folder at a time, for its main declarations (exported functions, types, constants, file formats), look for the other end. Read only a few lines around each candidate. Done when every folder is covered.
   - `graphify explain "<name>"` and `graphify path "<a>" "<b>"` for connections across folders.
   - The same concept under another spelling (`folderPlan` / `folder_plan`), the same string literal (file name, JSON key, event or schema name), or a fixture used on both sides.
4. For each candidate that meets the bar: `dplex node link <a>#<symbol> <b>#<symbol> --format human`, with the symbol as declared (`Outer.name` for a method). Done when every kept candidate is linked.
5. `dplex check --format human` and `dplex node list <folder> --format human`. Done when check is clean.
6. Tell the human the `graphify-out` folder is no longer needed; delete it only if they agree.

## Report

Links added (`a -> b: why`) grouped by folder, and how many candidates you rejected.

To link later changes, start the `dplex-weave-as-you-go` skill: it runs `dplex weave --changed` and links what a task changed. `dplex check --fix` drops links to deleted code.

<!-- installed by `dplex init --agents`; refresh with `dplex init --agents --update` -->
