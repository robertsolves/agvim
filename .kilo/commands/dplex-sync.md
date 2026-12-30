---
description: Use after code or a spec changed, to find code-doc pairs where one side changed after the other (dplex drift) and fix the stale side or ask the human which is right.
disable-model-invocation: true
argument-hint: "[files or folders]"
---

# /dplex-sync

Check that the code and docs in `$ARGUMENTS` (default: the whole project) still agree, and fix what drifted. A code-doc pair is a node in code linked to a node in a doc: the code implements that section. The human owns the spec: never change what a doc requires without their yes.

## Steps

1. Clean up: `dplex check --fix --repair node-links,nodes` (drops links to things that are gone and the nodes left linking nowhere). Done when you have said what it changed, if anything.
2. Find drift: `dplex drift $ARGUMENTS --format human`. Each pair shows its status, both places, each side's last commit, the commits since on the side that moved, and a key in brackets. Exit 0 means every pair is in step: go to step 6. Done when you have the list.
3. Judge each pair, one at a time. Read only the doc section (`dplex node read <uuid> --format human`), the code range and the listed commits (`git show <sha> -- <file>`, only the hunks for those lines). Done when each pair has a verdict:

   | Status | Verdict |
   |---|---|
   | `doc-newer` | Spec changed after the code. Behaviour changed: the code is stale, propose the code change. Only reworded: in step. |
   | `code-newer` | Code changed after the spec. If the doc no longer describes it, either the doc is stale (change intended) or the code broke the spec. The human decides, unless the commit message or a TODO or changelog entry settles it. |
   | `both-changed` | Compare the two; say where they disagree. |
   | Same meaning, only touched | In step. |

4. Ask the human about the pairs that need a decision, at most four questions at a time. Each gives one line of evidence (the doc sentence, the code line, which commit moved which side) and forced choices: "Update the code to the spec (Recommended)", "Update the spec to the code", "Both are right, mark in step", "Leave for later". Done when each has an answer.
5. Make the agreed edits (keep doc headers and node comments) and run the relevant tests. For every pair now in step, including those that only needed a look: `dplex drift --synced "<key>"` (repeat `--synced` for several). It records the current commit, so commit first if the human wants a commit. Done when every settled pair is recorded.
6. Close gaps: code you read or changed that implements a doc section but has no link gets one, `dplex node link <code>#<symbol> "<doc>#<Heading>"`, to the most specific section, never an overview, status line or task list. Done when `dplex check --format human` is clean.

## Report

Pairs checked; which side was stale in each and what you changed; what the human decided; pairs left for later; links added.

<!-- installed by `dplex init --agents`; refresh with `dplex init --agents --update` -->
