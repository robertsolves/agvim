#!/bin/sh
# Check Deplexium metadata in the Markdown files under a folder (default: .).
# Reports files without an id, node ids that are not UUIDs or are used twice, links to a
# document or node that does not exist, nodes that link nowhere and that nothing names
# (orphans), and lines in the old form (run `dplex migrate`). Exit 1 on problems.
# Agent instruction files (YAML front matter on line 1, or a command for Cursor, which has none) are skipped, and an
# AGENTS.md may go without a header, as in `dplex check`.
# Comments kept out of the files are read from .deplexium/links.jsonl under the folder.
dir=${1:-.}
orphans=$(mktemp)
list=$(mktemp)
find "$dir" -name '*.md' -not -path '*/node_modules/*' -not -path '*/.git/*' -not -path '*/target/*' -not -path '*/.deplexium/recovery/*' | sort > "$list"
# Files Git ignores (logs, caches) are not documents.
if git -C "$dir" rev-parse >/dev/null 2>&1; then
  ignored=$(git -C "$dir" check-ignore --stdin < "$list" 2>/dev/null)
  [ -n "$ignored" ] && printf '%s\n' "$ignored" | grep -vxF -f - "$list" > "$list.keep" && mv "$list.keep" "$list"
fi
# awk reads the list itself: paths may hold spaces, and every file is seen by one run.
awk -v orphans="$orphans" -v list="$list" -v dir="$dir" -v records="$dir/.deplexium/links.jsonl" '
BEGIN {
  while ((getline path < list) > 0) ARGV[ARGC++] = path
  while ((getline rec < records) > 0) keep(rec)
}
# A comment that is in no file but the links file: a document header there is the header of its document, and every id
# it names is known.
function keep(rec,    f, t) {
  if (!match(rec, /^\{"file":"([^"\\]|\\.)*"/)) return
  f = substr(rec, 10, RLENGTH - 10); gsub(/\\"/, "\"", f); f = dir "/" f
  if (rec ~ /"top":true/ && match(rec, /"id:[ \t]*[0-9A-Fa-f-]+/)) {
    t = substr(rec, RSTART + 4, RLENGTH - 4); sub(/^[ \t]+/, "", t); doc[f] = t; ids[tolower(t)] = f
  }
  while (match(rec, /[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/)) { t = substr(rec, RSTART, RLENGTH); known[t] = 1; named[t] = 1; rec = substr(rec, RSTART + RLENGTH) }
}
function problem(msg) { print msg; bad = 1 }
function addlinks(src, text,    n, i, parts, t) {
  t = text; sub(/ *-->.*/, "", t); gsub(/"/, "", t); gsub(/ /, "", t)
  n = split(t, parts, ",")
  for (i = 1; i <= n; i++) if (parts[i] != "") { links[++count] = tolower(parts[i]); from[count] = src; named[tolower(parts[i])] = 1 }
}
FNR == 1 { fence = 0; inhead = 0; file = FILENAME; agent = ($0 == "---" || FILENAME ~ /(^|\/)\.cursor\/commands\//); if (!agent) files[file] = 1 }
agent { next }
/^[ \t]*(```|~~~)/ { fence = !fence; next }
fence { next }
FNR <= 3 && /^<!-- Deplexium/ { inhead = 1 }
inhead {
  if ($0 ~ /^id:/) { t = $0; sub(/^id:[ \t]*/, "", t); sub(/[ \t]+$/, "", t); doc[file] = t; ids[tolower(t)] = file }
  if ($0 ~ /^links:/) { t = $0; sub(/^links:/, "", t); addlinks(file, t) }
  if ($0 ~ /-->/) inhead = 0
  next
}
/^[ \t]*<!-- deplexium:(node id=|mark)/ { problem(file ":" FNR ": old form; run `dplex migrate`"); next }
/^[ \t]*<!-- deplexium:node-end / { next }
/^[ \t]*<!-- deplexium:node / {
  l = $0; t = l; sub(/^[ \t]*<!-- deplexium:node[ \t]+/, "", t); sub(/[ \t].*/, "", t)
  if (t !~ /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/) problem(file ":" FNR ": node id " t " is not a lowercase UUID")
  if (t in nodes) problem(file ":" FNR ": node id " t " is also used in " nodes[t])
  nodes[t] = file ":" FNR
  p = index(l, "links="); if (p) { u = substr(l, p + 6); sub(/[ ]*-->.*/, "", u); addlinks(file, u); linking[t] = 1 }
  next
}
{ # A node named in prose (`#<uuid>`, `(<uuid>)`) counts as linked.
  s = $0
  while (match(s, /[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/)) { named[substr(s, RSTART, RLENGTH)] = 1; s = substr(s, RSTART + RLENGTH) }
}
END {
  for (f in files) if (!(f in doc) && f !~ /(^|\/)AGENTS\.md$/) problem(f ": no Deplexium header with an id (open it once in Deplexium)")
  for (i = 1; i <= count; i++) {
    t = links[i]; sub(/#.*/, "", t)
    if (!(t in ids) && !(t in nodes) && !(t in known)) problem(from[i] ": link to unknown document or node " links[i])
  }
  for (t in nodes) if (!(t in linking) && !(t in named)) print t " " nodes[t] > orphans
  exit bad
}' < /dev/null
bad=$?
rm -f "$list"
# A node may be named only from code (a node in code links to it).
while read -r id where; do
  if ! grep -rIq --exclude-dir=.git --exclude-dir=node_modules --exclude-dir=target --exclude='*.md' "$id" "$dir"; then
    echo "$where: node $id links nowhere and nothing names it (orphan; \`dplex check --fix\` removes it)"
    bad=1
  fi
done < "$orphans"
rm -f "$orphans"
[ "$bad" = 0 ] && echo "Deplexium metadata is consistent."
exit "$bad"
