---
description: Reference for the deplexium skill - every dplex command, work items, the findings file, checks, the file format and the grep fallback.
---

# Deplexium reference

Detail for the [deplexium skill](SKILL.md): every command, work items, findings, the file format and
the grep fallback.

## Places

A place is a UUID, a document path, `path:LINE` (the node whose lines hold that line), or
`path#Heading` (`path#symbol` in code). Output is JSON when piped; add `--format human` when you read
it yourself. `node scan` gives exact positions and file hashes.

## Finding

```sh
dplex node find <place>              # a node or doc and every place linked to it, sections first
dplex node read <place> [--linked]   # the text it names (and of every linked place)
dplex node scan src/a.ts docs/b.md   # every node, link and path link in these files, with lines
dplex node list [paths]              # every node, with what it names
dplex cites [paths]                  # path links: which files each doc names, and where
dplex check                          # orphans, broken links, duplicate ids, unclosed nodes
```

Prefer `read` over opening whole files. To understand a topic, start at a doc, run
`dplex node scan <file>` and read the linked places. Links are the author's own map; follow them
before searching the whole repo.

## Linking

```sh
dplex node link "docs/AUTH.md#Session refresh" src/auth.ts:40  # makes the nodes it needs, links them
dplex node link <uuid> docs/X.md:22                            # a node to the block at line 22
dplex node wrap src/auth.ts --lines 40:88 --link <uuid>        # a node with an end, around lines 40-88
dplex node unlink <a> <b>                                      # removes the link and any orphaned node
dplex node remove <uuid>                                       # removes exactly what was added
dplex node new                                                 # a fresh UUID
```

- `dplex` refuses places that would break a file: inside strings or code fences, crossing regions,
  inside the document header.
- **Plans:** `--plan .deplexium/plans/<name>.json` stages instead of writing. Line numbers in later
  commands stay those of the unchanged files. `dplex apply <plan> --preview` shows the diff;
  `dplex apply <plan>` writes it.
- **Stale positions:** pass `--expect-hash <hash>` from `find` or `scan` output. `dplex` refuses
  (exit 5) if the file changed since.
- An old `deplexium:link <path>#<symbol>` comment is the retired form. `dplex check` reports it;
  `dplex migrate --write` turns it into nodes.

## Work items

`dplex` calls no AI model (`dplex review`, which only the human turns on, starts their own Claude Code). It does the heavy part (scanning, numbering lines, picking candidates,
redacting secrets, checking answers, writing safely) and hands you **work items** to decide.

| Command | Work items |
| --- | --- |
| `dplex node suggest [paths]` | which code implements which doc section |
| `dplex weave [paths]` | links between related doc sections |
| `dplex weave --changed` | links between the sections and code Git says you changed (`--since <commit>` once committed) |
| `dplex weave --review [paths]` | existing links, to drop the ones that no longer hold |
| `dplex audit --agent` | contradictions and stale claims (reports only) |
| `dplex layout --layers agent` | layers for the canvas |

1. `mkdir -p .deplexium/work && dplex node suggest src/auth > .deplexium/work/items.json`
2. Read `instructions` and each item. Write `{"answers": [...]}` in the shape of `answer_format` to a file.
3. `dplex node suggest --answers <file>` checks the answers and stages a plan. Show the human the
   printed `dplex apply <plan> --preview` command.

**Weave:** items offer links already written in the prose first (marked `"text"`), then sections with
similar words, each place once by key. With `--changed` the places are the sections and the code
declarations Git says you changed (code keyed as `path#symbol`); two that changed together come
before similar words (marked `"changed"`), and two declarations in one language are never offered.
Answer only the links to make: `{"links": [{"from": "<key>", "to": "<key>", "why": "..."}]}`, and
optionally `"unlink": [{"from", "to"}]`. With `--changed`, `links` lists the links your changes
have already: judge those first, and drop the ones that no longer hold. Ends can be keys, node UUIDs, `path#Heading` or
`path#symbol`. Link from the place whose reader needs the other, to the most specific section. About
three links per section at most. Never link from an index or status list.

Keys (`dplex auth`, `dplex doctor`) are only for the completion `dplex serve` gives the app. You never
need one.

## Findings file

While the app runs, `dplex serve` rewrites `.deplexium/findings.json` after every change to docs or
code. It holds `counts` by severity, every finding (`rule`, `path`, `line`, `message`), `"server":
"running"` or `"stopped"`, and `"generated"` (when the scan ran).

- Fix `error` first, then `warning` (a broken link, a missing path), then `info`.
- The file is replaced whole: a finding that is gone is fixed.
- When the server is stopped the file is the last scan. `dplex check` is never stale.

## Checks

```sh
dplex check                 # ids, nodes, links, header fields (docs and code)
dplex check --fix           # repairs with one answer: orphans, dead links, broken node comments
dplex audit                 # missing paths, npm scripts and dplex commands, ambiguous heading
                            # references, diverging skill copies, CLAUDE.md vs AGENTS.md
dplex missed                # lines elsewhere that your change may have left out of step: a guess by words
                            # and history, no links needed; --since <commit> for committed work
dplex drift [paths] --brief # which side of each code-doc link changed last (doc-newer, code-newer)
dplex layout                # preview: fix overlaps, place new docs, a few useful moves
dplex layout --mode fresh   # preview a whole new layout
dplex links                 # whether the link comments are in the files
dplex links restore         # put them back, when `check` reports `links/out`
```

- `links/out` means a person keeps the link comments out of the files, in `.deplexium/links.jsonl`.
  Until they are back `dplex` shows no link there. Ask before you run the command it names.
- Where `dplex links` says that Git takes the comments out of every commit, the files on disk have them:
  work as always. Commit `.deplexium/links.jsonl` with your change, and never edit it by hand.
- All read `.gitignore`, then `.deplexiumignore`, which wins. A code file with a Deplexium comment whose language
  has no comment style is reported (`node/unreadable-file`), not skipped.
- Deliberate exceptions go in `.deplexiuminfo` at the project root, under `ignores:`, each with
  `rule`, `file`, `match` and `reason`. `dplex audit` reports ignores that no longer match.
- Exit codes: 0 ok, 1 check findings, 2 usage, 3 not found, 4 AI unavailable, 5 file changed since
  read, 6 refused write.

## The format

```

# Title

<!-- deplexium:linked with src/a.ts#name; docs/b.md#Heading (linked places change together) -->   <- written by dplex
<!-- deplexium:node <uuid> links=<uuid>,<uuid> -->   <- only above something that is linked
## A linked section
```

- The header is the first thing in the file. The `links:` line exists only when set.
- A document's place and layer on the canvas live in `.deplexium/project.jsonc` (`docs`, by document
  id), not in the file. Leave them to Deplexium and `dplex layout`.
- Skills and slash commands (YAML front matter on line 1) never get a header.
- A link target is a node UUID or a document UUID. Links are stored at one end;
  `dplex node find` finds them from either end.
- The `deplexium:linked` line above a node comment names the linked places in words, at both ends:
  `path#Heading`, `path#symbol`, `path#Heading (table)`, `path "first words"` or a whole document's
  `path`. It holds no link. `dplex` writes it with the node; `dplex check` reports one that is out of
  date (`node/linked-line`) and `dplex check --fix` rewrites it.

## Without dplex

Set `S` to this skill's folder to use the scripts.

```sh
rg -n "<uuid>"                      # a node or doc and every link to it, in docs and code
rg -n -A1 "deplexium:node <uuid>"   # a node and the line it names
rg -n -B1 "deplexium:node <uuid>"   # a node and, above it, in words where its links lead
rg -l "^id: <docId>"                # which file is doc <docId>
rg -n "^id: " -g '*.md'             # every doc and its id
sh $S/links.sh                      # every link, as  docs/a.md#Heading -> README.md#Heading
sh $S/links.sh docs/a.md            # links touching one file (either direction); an id works too
sh $S/check.sh                      # files with no header, bad or duplicate ids, links to nothing, orphans
sh $S/init.sh docs/new.md           # give a file a header without opening Deplexium
```

The scripts need only `sh`, `awk`, `find`, `grep` and `uuidgen` (or `/proc`); they run on macOS and
Linux.

## Creating a doc

Write the Markdown, then `sh $S/init.sh path/to/new.md`. Link its sections with `dplex node link`.
Finish with `dplex check` (or `sh $S/check.sh`) and fix what it reports.

## What Deplexium does for you

- Opening a doc in Deplexium adds a missing header. A doc edited on disk reloads in the app within a
  couple of seconds.
- `dplex serve`, while the app runs, removes orphan nodes, repairs node comments with one obvious fix
  (a lost `-->`), and repoints paths to files that moved. Do not rely on it.
- Docs may span several projects (folders). IDs are unique across all of them, so links work across
  projects.
- Projects from before nodes (node lines below headings, `deplexium:mark` comments) are converted once
  with `dplex migrate`.

## Install

`dplex init --agents` installs, for every agent tool it finds (`--tools` picks them):

- this skill in `.claude/skills/deplexium/` and `.agents/skills/deplexium/`, and the
  `dplex-weave-as-you-go` skill beside it;
- the `/dplex-link`, `/dplex-find`, `/dplex-suggest`, `/dplex-weave`, `/dplex-reweave`,
  `/dplex-weave-code`, `/dplex-sync` and `/dplex-check` commands for Claude Code, OpenCode, Kilo,
  Gemini CLI and Cursor (freebuff, and Codex with its plugin, get each as a skill of the same name);
- a short section in `AGENTS.md`.

`dplex remove` takes it all out again. `dplex init --agents --update` refreshes it.

<!-- installed by `dplex init --agents`; refresh with `dplex init --agents --update` -->
