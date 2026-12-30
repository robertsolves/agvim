#!/bin/sh
# Give Markdown files a Deplexium header with a new document id, without opening Deplexium.
# Headings need no node: a node is added only when something is linked (`dplex node link`).
# Files that already have a header are left alone.
# usage: init.sh file.md [file.md ...]
uuid() { uuidgen 2>/dev/null | tr 'A-Z' 'a-z' || cat /proc/sys/kernel/random/uuid; }
for file in "$@"; do
  [ -f "$file" ] || { echo "$file: not a file" >&2; continue; }
  # The header is the first line that is not blank. Front matter must stay on line 1: such a file is an agent's.
  first=$(awk 'NF { print; exit }' "$file")
  printf '%s\n' "$first" | grep -qi '<!--[[:space:]]*deplexium' && continue
  [ "$(head -n 1 "$file" | tr -d '\r')" = "---" ] && { echo "$file: starts with front matter, left alone" >&2; continue; }
  tmp=$(mktemp)
  {
    echo "<!-- Deplexium. Do not edit or delete this comment or any deplexium:node comment; their IDs link the documents."
    echo "id: $(uuid)"
    echo "-->"
    echo ""
    cat "$file"
  } > "$tmp"
  cat "$tmp" > "$file"
  rm -f "$tmp"
  echo "$file: header added"
done
