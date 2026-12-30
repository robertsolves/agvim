#!/bin/sh
# Print every Deplexium link as `file#What -> file#What`, resolved from ids, where What is the
# heading or first words below the node. With an argument (a file path, a document id or a node
# id) only links touching it are shown, in either direction.
# usage: links.sh [file-or-id] [folder]
want=$1
dir=${2:-.}
list=$(mktemp)
find "$dir" -name '*.md' -not -path '*/node_modules/*' -not -path '*/.git/*' -not -path '*/target/*' | sort > "$list"
# awk reads the list itself: paths may hold spaces, and every file is seen by one run.
awk -v want="$want" -v list="$list" '
BEGIN { while ((getline path_ < list) > 0) ARGV[ARGC++] = path_ }
function addlinks(src, node, text,    n, i, parts, t) {
  t = text; sub(/ *-->.*/, "", t); gsub(/"/, "", t); gsub(/ /, "", t)
  n = split(t, parts, ",")
  for (i = 1; i <= n; i++) if (parts[i] != "") { count++; srcfile[count] = src; srcnode[count] = node; target[count] = tolower(parts[i]) }
}
FNR == 1 { fence = 0; inhead = 0; file = FILENAME; pending = ""; if (file != "") files[file] = 1 }
/^[ \t]*(```|~~~)/ { fence = !fence; if (pending != "") { title[pending] = "code block"; pending = "" }; next }
fence { next }
FNR <= 3 && /^<!-- Deplexium/ { inhead = 1 }
inhead {
  if ($0 ~ /^id:/) { t = $0; sub(/^id:[ \t]*/, "", t); sub(/[ \t]+$/, "", t); doc[file] = t; path[tolower(t)] = file }
  if ($0 ~ /^links:/) { t = $0; sub(/^links:/, "", t); addlinks(file, "", t) }
  if ($0 ~ /-->/) inhead = 0
  next
}
/^[ \t]*<!-- deplexium:node / {
  l = $0; t = l; sub(/^[ \t]*<!-- deplexium:node[ \t]+/, "", t); sub(/[ \t].*/, "", t)
  where[t] = file; pending = t
  p = index(l, "links="); if (p) { u = substr(l, p + 6); sub(/[ ]*-->.*/, "", u); addlinks(file, t, u) }
  next
}
pending != "" && !/^[ \t]*$/ { w = $0; sub(/^#+[ \t]+/, "", w); title[pending] = substr(w, 1, 60); pending = "" }
function label(id,    f) {
  if (id == "") return ""
  if (id in path) return path[id]
  if (id in where) return where[id] "#" ((id in title) ? title[id] : id)
  return id " (not found)"
}
END {
  for (i = 1; i <= count; i++) {
    from = srcnode[i] != "" ? label(srcnode[i]) : srcfile[i]; to = label(target[i])
    if (want == "" || index(from, want) || index(to, want) || want == srcnode[i] || want == target[i] || want == doc[srcfile[i]]) print from " -> " to
  }
}' < /dev/null
rm -f "$list"
