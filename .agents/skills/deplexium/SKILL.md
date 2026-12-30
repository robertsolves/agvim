---
name: deplexium
description: How to find, connect and edit things in a project that uses Deplexium - Markdown docs with `<!-- Deplexium` headers, `deplexium:node <uuid> links=…` comments that link a heading, code block, table or piece of code to other places, in docs and in code - using the `dplex` CLI. Use when writing, changing, moving or deleting code or docs in such a project, when looking for where an idea, feature, doc or section lives, when checking what else must change with something you edit, or when adding links between docs, between code and docs, or between pieces of code.
---

# Working with Deplexium documents

Deplexium links places in a project: a doc section, a code block, a table, a function. Linked places
belong together. **When you change one, look at the others.** The `dplex` CLI finds, reads, adds and
checks links, with exact line numbers. Use it before searching by hand. Without `dplex`, use the grep
recipes in [reference.md](reference.md#without-dplex).

More detail (every command, work items, findings, the file format, grep fallback): [reference.md](reference.md).

## Nodes

A **node** is a comment with a UUID. It sits on its own line **directly above** what it is about.

```markdown
<!-- deplexium:linked with src/auth.ts#refreshSession (linked places change together) -->
<!-- deplexium:node 3f1c9a7e-2b44-4d0e-9c1a-7e5d2f8b6a10 links=0b6c2f0e-6f3a-4c55-9a51-2d8e4d1f7a90 -->
## Session refresh
```
```ts
// deplexium:linked with docs/AUTH.md#Session refresh (linked places change together)
// deplexium:node 0b6c2f0e-6f3a-4c55-9a51-2d8e4d1f7a90
export async function refreshSession(token: string) { /* ... */ }
```

- It names a heading (its whole section), a code block or diagram, a table, a paragraph or list, or
  in code the declaration below it.
- `links=` lists the UUIDs of linked nodes or documents, comma-separated, no spaces. A link is
  written at one end and works both ways.
- The line above it, `deplexium:linked with <path>#<name>; …`, says in words where its links lead.
  **Read those places before you change this one.** `dplex` writes that line and keeps it right
  (`dplex check --fix`): never write or edit it yourself.
- `deplexium:node-end <uuid>` closes a node that covers exactly the lines in between.
- A node exists **only while it is linked**. Headings need no node.
- A doc that names an existing file by path (in backticks or a Markdown link) has a **path link**.
  Nothing is written for it. `dplex cites` lists them.
- IDs never change, even when files move or headings are renamed.

## External links, named groups and automatic map

Deplexium stores links out of source files by default in two project files:

- `.deplexium/groups.jsonl`: semantic named groups (`thing`, `why`, and resiliently anchored places with `"origin": "auto"` or `"manual"`). Generated once with `dplex map` and kept up to date automatically on every commit via `dplex map upkeep`.
- `.deplexium/links.jsonl`: externalized node comments and document headers, tracking `"origin": "manual"` vs `"auto"`. Re-show them anytime with `dplex links show [--manual|--auto]` and hide them again with `dplex links strip`.

**Quick manual linking:** drop a matching shorthand tag above any two or more places in code or Markdown (`// dplex:link mytag`, `# dplex:link mytag`, or `<!-- dplex:link mytag -->`) and run `dplex links strip` (or `dplex index`). Deplexium promotes the tag to real UUIDs, stores the links externally with `"origin": "manual"`, and strips the temporary comments. Manual links and groups are never overwritten by `dplex map` or `dplex map upkeep`.

## Before you change something

```sh
dplex find "<topic keywords>" --format human   # linked groups matching a topic (fast local lookup, no AI)
dplex find <path>[:<line>] --format human      # linked groups and nodes touching a file or line
dplex node find <path>:<line> --format human   # what this place links to; also <uuid>, path#Heading, path#symbol
dplex node scan <file> --format human          # everything linked in a file
dplex cites <file> --format human              # docs that name this file by path
```

Read every linked place and change them together. A note that starts "Deplexium:" under a request
lists the named groups and linked places that match the request's words: start there directly, and
read each place before you rely on it. In Claude Code, Antigravity (`agy`), Codex and opencode hooks
surface linked places automatically with your request and after reads/edits; you do not need to run
`dplex find` or `dplex node find` manually when a hook already named them. In tools without hooks
(`freebuff`, Kilo, Cursor, Gemini CLI), run `dplex find "<topic>" --format human` before exploring
and `dplex find <path>:<line> --format human` before editing. Add `--format human` whenever you read
output yourself; piped output is JSON.

## Nodes in code

A node in code ties a declaration to a place that must stay in step with it, when nothing in the code
shows that: another declaration (`path#symbol`) or the **doc section the code implements**. It uses
the file's comment style.

```ts
// deplexium:node 7d2e4b1a-9c3f-4e8d-a6b5-1f0e2d3c4b5a links=0b6c2f0e-6f3a-4c55-9a51-2d8e4d1f7a90
export function folderPlan(files: string[]) { /* ... */ }
```

- **Reading:** run `dplex node find <path>:<line>` (or `dplex node read <path>:<line> --linked`) and
  change the linked places together. `dplex node list <file|dir>` lists nodes in code.
- **Adding:** you decide. When you see that two places have to be understood together and nothing in
  them shows it, link them, in the same step as other work:
  `dplex node link <a>#<symbol> <b>#<symbol>`. Code that implements a doc section links to the most
  specific section that states its rule (never an overview or task list):
  `dplex node link src/x.ts#fn "docs/X.md#Heading"`.
- **Link only what imports, calls and a grep would not show:** a rule mirrored in another language,
  two sides of one file format or protocol, code and the fixture or config it must match, an
  invariant split across files. Never link a caller to what it calls. A few links per file at most.
- **After changing a spec or its code:** `dplex drift <paths> --brief`. If the other side is stale,
  fix it (code) or ask the human (spec), then `dplex drift --synced "<key>"`.

## Adding and changing links

Never type UUIDs by hand. Either use `dplex node link` or drop matching shorthand `dplex:link <tag>`
comments and run `dplex links strip`.

```sh
dplex node link "docs/AUTH.md#Session refresh" src/auth.ts:40  # links them (externally if .deplexium/links.jsonl exists)
dplex node link a.py:12 b.ts:34 --thing "Session expiry" --why "Both enforce the timeout"
dplex node unlink <a> <b>                                      # removes the link and any orphaned node
dplex map                                                      # generate/refresh the semantic map + auto post-commit upkeep
dplex map upkeep                                               # incremental update for recent commits
```

- **Review first:** add `--plan .deplexium/plans/<name>.json`, show the human
  `dplex apply <plan> --preview`, then run `dplex apply <plan>` when they agree.
- **Moving** code or a section: move its node with it, directly above it.
- **Deleting:** delete its node (and node-end), then run `dplex check --fix`.

## Rules

1. Never agree to a plugin's permissions yourself: never run `dplex plugin install … --allow` or
   `dplex plugin allow`. Show the person the command and what the plugin asks for; let them run it.
2. Never edit, reorder or delete a document header, node comment or `deplexium:linked` line by
   hand, except to move a node and its line with what they name or delete them with it. Never change
   a UUID.
3. Never add a node that links nowhere. Use `dplex node link`, which adds both ends.
4. A copied node must not keep a UUID that already exists. Remove it, or get a new one with
   `dplex node new`.
5. When you split a doc, the original file keeps its header. Give a new file a header with
   `sh .deplexium/skills/deplexium/init.sh <file>`.
6. Never run `dplex layout --write` without the human: it moves documents they may know by place.

## Before you finish

Only if the person asked to link what the task changed: follow the steps in
`dplex-weave-as-you-go/SKILL.md`, beside this skill's folder. They start from this command, which
reads from Git the doc sections and the functions, types and constants you changed and offers pairs
to link, such as code and the section that changed with it. You keep the pairs that belong together;
five links or fewer apply at once, more go to the human as a plan.

```sh
dplex weave --changed        # candidate links among what you changed; --since <commit> once committed
```

Then check:

```sh
dplex missed --format human  # lines elsewhere your change may have left out of step; a guess, no links needed
dplex check --format human   # ids, nodes, links, headers; --fix repairs what has one answer
dplex audit --format human   # missing paths and commands, ambiguous headings, diverging skill copies
```

While the app runs, read `.deplexium/findings.json` first ([reference](reference.md#findings-file)).

<!-- installed by `dplex init --agents`; refresh with `dplex init --agents --update` -->
