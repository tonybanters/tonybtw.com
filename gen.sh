#!/usr/bin/env bash
set -eu

TPL=template.html
OUT=public
YT="https://www.youtube.com/@tony-btw"
GH="https://github.com/tonybanters"

fm()     { awk 'NR==1&&$0=="---"{f=1;next} f&&$0=="---"{exit} f' "$1"; }
field()  { printf '%s\n' "$1" | sed -n "s/^$2: *//p" | head -1 | sed 's/^"//; s/"$//'; }
tagsof() { printf '%s\n' "$1" | sed -n 's/^tags: *//p' | head -1 | tr -d '[]"' | tr ',' ' '; }
esc()    { printf '%s' "$1" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g'; }
fdate()  { date -d "$1" +"%B %-d, %Y" 2>/dev/null || printf '%s' "$1"; }
tslug()  { printf '%s' "$1" | tr 'A-Z' 'a-z' | sed 's/[^a-z0-9]\{1,\}/-/g; s/^-//; s/-$//'; }

render() { # out title section buffer showtitle(0|1) ; body on stdin
  out=$1; title=$2; sec=$3; buf=$4; show=$5; extra=""
  [ "$show" = 1 ] && extra="-M showtitle=true"
  mkdir -p "$(dirname "$out")"
  pandoc --template="$TPL" -s -M title="$title" -M section="$sec" -M buffer="$buf" $extra -o "$out"
}

tut_sorted() {
  for f in content/tutorial/*/index.md; do
    b=$(fm "$f"); printf '%s\t%s\n' "$(field "$b" date)" "$(basename "$(dirname "$f")")"
  done | sort -r
}
comm_sorted() {
  for f in content/community/*/index.md; do
    b=$(fm "$f"); printf '%s\t%s\n' "$(field "$b" date)" "$(basename "$(dirname "$f")")"
  done | sort -r
}

tut_card() {
  f="content/tutorial/$1/index.md"; b=$(fm "$f")
  img=$(field "$b" image); t=$(esc "$(field "$b" title)")
  d=$(fdate "$(field "$b" date)"); desc=$(esc "$(field "$b" description)")
  cat <<EOF
<div class="tutorial-card">
  <a href="/tutorial/$1/"><img class="tutorial-card-image" src="$img" alt="$t" loading="lazy"></a>
  <div class="tutorial-card-title"><a href="/tutorial/$1/">$t</a></div>
  <div class="tutorial-card-date">$d</div>
  <div class="tutorial-card-description">$desc</div>
</div>
EOF
}

comm_card() {
  f="content/community/$1/index.md"; b=$(fm "$f")
  t=$(esc "$(field "$b" title)"); d=$(fdate "$(field "$b" date)")
  au=$(esc "$(field "$b" author)"); desc=$(esc "$(field "$b" description)")
  tags=""
  for tg in $(tagsof "$b"); do
    tags="$tags<a class=\"ctag\" href=\"/tags/$(tslug "$tg")/\">$(esc "$tg")</a> "
  done
  cat <<EOF
<div class="tutorial-card">
  <div class="tutorial-card-title"><a href="/community/$1/">$t</a></div>
  <div class="tutorial-card-date">by $au &middot; $d</div>
  <div class="tutorial-card-description">$desc</div>
  <div class="card-tags">$tags</div>
</div>
EOF
}

# ---------- home ----------
{
  cat <<EOF
<section class="hero-section" style="padding:2rem 1rem;text-align:center;">
<h1 style="font-size:2.5rem;font-weight:800;margin-bottom:1rem;">Creating <span style="color:var(--cyn);">Quick and Painless</span> Linux Tutorials</h1>
<p style="font-size:1.2rem;max-width:700px;margin:0 auto 2rem auto;">My name is Tony, and I encourage you all to visit the command line and learn how to maneuver the CLI. Installing Linux distributions, window managers, text editors, and more will help you grow not only as a developer, but as a computer enthusiast.</p>
<div style="margin-top:1.5rem;">
<a href="$YT" class="btn-primary">YouTube Channel</a>
<a href="/support/" class="btn-outline" style="margin-left:1rem;">Support!</a>
<a href="$GH" class="btn-outline-secondary" style="margin-left:1rem;">Github</a>
</div>
</section>
<section style="margin-bottom:4rem;">
<h2 style="text-align:center;font-size:1.8rem;">Recent Tutorials</h2>
<p style="text-align:center;margin-bottom:2rem;">Stay tuned for new videos and writeups!</p>
<div class="recent-tutorials-grid">
EOF
  tut_sorted | head -3 | while IFS="$(printf '\t')" read -r d s; do tut_card "$s"; done
  cat <<EOF
</div>
<div style="text-align:center;margin-top:2rem;"><a href="/tutorial/" class="btn-primary">Explore All Tutorials</a></div>
</section>
EOF
} | render "$OUT/index.html" "Tony, btw." home index 0

# ---------- tutorial list ----------
{
  echo '<div class="tutorial-grid">'
  tut_sorted | while IFS="$(printf '\t')" read -r d s; do tut_card "$s"; done
  echo '</div>'
} | render "$OUT/tutorial/index.html" "Tutorials" tutorial index 1

# ---------- community list ----------
{
  echo '<div class="tutorial-grid">'
  comm_sorted | while IFS="$(printf '\t')" read -r d s; do comm_card "$s"; done
  echo '</div>'
} | render "$OUT/community/index.html" "Community" community index 1

# ---------- support ----------
{
  cat <<EOF
<div class="recent-tutorials-grid" style="margin-top:2rem;">
<div class="tutorial-card"><div class="tutorial-card-title">Subscribe on YouTube</div>
<div class="tutorial-card-description">Support the channel by subscribing &mdash; it's free and helps spread the word.</div>
<p style="margin-top:1rem;"><a class="btn-primary" href="$YT">Go to YouTube</a></p></div>
<div class="tutorial-card"><div class="tutorial-card-title">Donate via Square</div>
<div class="tutorial-card-description">Help keep the content flowing. Every contribution makes a difference.</div>
<p style="margin-top:1rem;"><a class="btn-outline" href="https://square.link/u/tC3glUCo">Donate via Square</a></p></div>
<div class="tutorial-card"><div class="tutorial-card-title">Support on Ko-Fi</div>
<div class="tutorial-card-description">Prefer Ko-Fi? Buy me a coffee and support future videos directly.</div>
<p style="margin-top:1rem;"><a class="btn-outline-secondary" href="https://ko-fi.com/tonybtw">Go to Ko-Fi</a></p></div>
</div>
EOF
} | render "$OUT/support/index.html" "Support the Channel" support index 1

# ---------- tags ----------
tagdir=$(mktemp -d)
for f in content/tutorial/*/index.md; do
  b=$(fm "$f"); s=$(basename "$(dirname "$f")")
  for tg in $(tagsof "$b"); do ts=$(tslug "$tg"); echo "tutorial:$s" >> "$tagdir/$ts"; echo "$tg" > "$tagdir/$ts.name"; done
done
for f in content/community/*/index.md; do
  b=$(fm "$f"); s=$(basename "$(dirname "$f")")
  for tg in $(tagsof "$b"); do ts=$(tslug "$tg"); echo "community:$s" >> "$tagdir/$ts"; echo "$tg" > "$tagdir/$ts.name"; done
done

index_body=$(mktemp)
echo '<div class="card-tags" style="font-size:1rem;">' > "$index_body"
for tf in "$tagdir"/*; do
  case "$tf" in *.name) continue;; esac
  ts=$(basename "$tf"); name=$(cat "$tagdir/$ts.name"); n=$(wc -l < "$tf")
  printf '<a class="ctag" href="/tags/%s/">%s (%s)</a>\n' "$ts" "$(esc "$name")" "$n" >> "$index_body"
  {
    echo '<div class="tutorial-grid">'
    while IFS= read -r entry; do
      type=${entry%%:*}; sl=${entry#*:}
      [ "$type" = tutorial ] && tut_card "$sl" || comm_card "$sl"
    done < "$tf"
    echo '</div>'
  } | render "$OUT/tags/$ts/index.html" "#$name" tags "$ts.org" 1
done
echo '</div>' >> "$index_body"
render "$OUT/tags/index.html" "Tags" tags index 1 < "$index_body"
rm -rf "$tagdir" "$index_body"

echo "generated home, lists, support, tags"
