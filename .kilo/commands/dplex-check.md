---
description: Use after editing docs or code, or when links look wrong, to find Deplexium header, node and link problems that mislead people and agents and fix them with the human.
disable-model-invocation: true
argument-hint: "[files or folders] [--ai]"
---

# /dplex-check

Check Deplexium headers, nodes and links in `$ARGUMENTS` (default: the whole project) and fix them.

`--ai` belongs to this command, not to `dplex`: if present, note it (it turns on step 4) and remove it from the paths below.

## Steps

1. Run `dplex check <paths> --format human` (ids, nodes, links) and `dplex audit <paths> --format human` (paths, commands, headings and skill copies that would mislead an agent). Done when you have every finding.
2. Fix what is safe: `dplex check --fix`. It removes orphan nodes and links to nothing, closes a node comment that lost its `-->` (`node/unterminated`), lowercases ids and drops a node-end with no node. For `node/old-format`, run `dplex migrate` (if the command is missing, `dplex plugin enable deplexium/migrate` first), show the preview, and run `dplex migrate --write` after a yes. Done when only findings that need a decision are left.
3. Propose a fix for each remaining finding and ask before changing anything. Done when each is fixed, or left with the human's reason.

   | Finding | Proposal |
   |---|---|
   | `node/missing-target` | Find what the link meant (`dplex node find <uuid> --format human`, `git log -S<uuid>`): relink with `dplex node link`, or remove it. |
   | `node/duplicate`, `md/duplicate-document` | Say which copy keeps the id. The other gets a new one: `dplex node new` (node) or `init.sh` (header). |
   | `node/crossed`, `node/end-without-node`, `node/nothing-below` | `dplex node find <uuid> --format human`, then `dplex node remove <uuid>` and link the right place again with `dplex node link` or `dplex node wrap`. |
   | `ref/missing-path`, `ref/done-but-missing`, `ref/missing-command` | Find the moved file or renamed command (`git log --follow`, a search) and propose it. If the mention is deliberate (a migration table, a planned file), propose a `.deplexiuminfo` entry under `ignores:` with `rule`, `file`, `match`, `reason`. |
   | `ref/duplicate-heading` | Link to the section's node UUID, or rename one heading. |
   | `ref/duplicate-skill`, `ref/agent-files-drift` | Say which copy is canonical; make the other a copy installed by `dplex init --agents`, or a pointer. |

4. Only with `--ai`: `mkdir -p .deplexium/work && dplex audit --agent --format json > .deplexium/work/audit-items.json`. Answer each item by its `instructions` (only real problems, with line and evidence), write the answers in the shape of `answer_format` to `.deplexium/work/audit-answers.json`, then run `dplex audit --answers .deplexium/work/audit-answers.json --format human`. Done when every item is answered. `ai/*` findings are advice: never change a doc for one without asking.
5. Run step 1 again. Done when you report what was fixed and what is left.

## Rules

- Never delete or rewrite a Deplexium header or a node comment by hand, except to move a node with what it names.

<!-- installed by `dplex init --agents`; refresh with `dplex init --agents --update` -->
