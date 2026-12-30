---
description: Use to find where an idea, node, document or section lives across code and docs, and everything linked to it.
disable-model-invocation: true
argument-hint: "<node or document UUID, path#Heading, path:line, or words>"
---

# /dplex-find

Find where `$ARGUMENTS` lives in the project and what is linked to it.

## Steps

1. Locate it. Done when you have the place, or you say nothing matches.
   - Topic keywords, a path, or `path:line`: `dplex find "$ARGUMENTS" --format human` (fast local lookup in the semantic link map and direct links).
   - A UUID or `path#Heading`: `dplex node find <it> --format human`.
2. Read the linked line ranges directly (or `dplex node read <place> --linked --format human` for node links). Run `dplex cites <path> --format human` to see which docs name the file by path. Open whole files only if that is not enough. Done when you know each place's role.

## Report

What it is; each place as `path:lines` with its role; the places linked to it and how (node, prose or path); any problems `find` reported.

<!-- installed by `dplex init --agents`; refresh with `dplex init --agents --update` -->
