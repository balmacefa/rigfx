#!/bin/bash
# rigfx UI/UX BUILDER - FULLY AUTONOMOUS.
# Every run pi SHIPS ONE SUBSTANTIAL new feature/section from a rotating roadmap
# (or invents a new one once the roadmap is done), pushes to main and redeploys live.
# Big visible changes by design - not timid cosmetic tweaks.
# Env: GITHUB_TOKEN, COOLIFY_TOKEN.
set -e
REPO=/home/node/.n8n/rigfx-work
APP_UUID=dwsxygvv4inbdfodvfnsn1zm
cd "$REPO"
AUTH="https://x-access-token:${GITHUB_TOKEN}@github.com/balmacefa/rigfx.git"

echo "== sync main =="
git fetch -q "$AUTH" main
git checkout -q -B main FETCH_HEAD
mkdir -p /tmp/rigfx.before && rm -rf /tmp/rigfx.before && cp -r site /tmp/rigfx.before

# --- rotating feature roadmap: "marker|one-line brief" ---
ROADMAP=(
"theme-toggle|A light/dark theme toggle button in the nav that persists the choice in localStorage and respects prefers-color-scheme; define both palettes as CSS variables."
"char-search|A live search/filter input above the gallery that filters the character cards by name as you type, with a result count and a graceful empty state."
"lightbox|Clicking a character GIF opens an accessible fullscreen lightbox (dialog) showing the GIF large with the character name + current move, Esc to close and arrow keys for prev/next character."
"stats|An animated stats band (characters, moves, total animations) whose numbers count up when scrolled into view (IntersectionObserver), derived at runtime from media/index.json + media/chars.json."
"compare|A compare mode: pick two characters from dropdowns and show the SAME selected move side by side so visitors can see one animation retargeted onto two different bodies."
"playground|A body-proportions playground: sliders for legS/torsoS/armS/headS/thick/widthS that live-build the chars2d JSON with a one-click Copy button, so visitors can design a character spec without any media."
"shortcuts|Keyboard navigation: left/right arrows cycle the active move, number keys jump to a move, and a subtle on-page hint listing the shortcuts; fully accessible."
"spotlight|A rotating character spotlight hero near the top that auto-cycles through characters every few seconds (pausable), showing one with a short flavor line, built from the loaded data."
"faq|A FAQ / use-cases section with an accessible accordion (details/summary) answering: who is this for, licensing, CPU vs GPU, how retargeting works, and how to contribute."
"social|Proper Open Graph + Twitter card meta tags, a share section with copy-link and share-to-X buttons, and a tasteful og image reference (reuse an existing media poster, do not add new media)."
)

BUILT=""
NEXT_NAME=""
NEXT_BRIEF=""
for entry in "${ROADMAP[@]}"; do
  name="${entry%%|*}"; brief="${entry#*|}"
  if grep -rq "rigfx-feature:${name}" site/ 2>/dev/null; then
    BUILT="${BUILT}${name} "
  elif [ -z "$NEXT_NAME" ]; then
    NEXT_NAME="$name"; NEXT_BRIEF="$brief"
  fi
done
echo "== already shipped: ${BUILT:-none} =="

if [ -n "$NEXT_NAME" ]; then
  echo "== building feature: ${NEXT_NAME} =="
  TASK="Implement this feature now, fully and ambitiously: [${NEXT_NAME}] ${NEXT_BRIEF}
When done, add an HTML comment marker exactly: <!-- rigfx-feature:${NEXT_NAME} shipped --> near the feature so it is tracked."
else
  echo "== roadmap complete -> invent a new substantial feature =="
  TASK="The roadmap is complete (already shipped: ${BUILT}). INVENT and implement ONE brand-new substantial, tasteful feature or whole new section that makes the site feel more alive and useful to a visitor evaluating rigfx. Make it real and interactive, not a cosmetic tweak.
When done, add an HTML comment marker exactly: <!-- rigfx-feature:<a-short-kebab-name> shipped --> near it."
fi

PROMPT="You are a senior product-minded front-end engineer and UI/UX designer working in this git repo for rigfx (a landing site for an open-source 2D pixel-art animation-retargeting tool). The live site is site/index.html.

${TASK}

SCOPE: You MAY create new files and edit any file under site/ (new sections, a new app.js, new css, even a new page linked from the nav). Keep the aesthetic consistent with the existing dark theme and CSS variables. Ship PRODUCTION-QUALITY, SELF-CONTAINED work (no build step, no npm, no external runtime deps; a CDN <link>/<script> is acceptable only if truly needed and tasteful).

HARD CONSTRAINTS (breaking these fails the run):
- Do NOT touch anything under site/media/ and do NOT edit any *.json file.
- Keep the inline data loader working: the page must still fetch media/index.json and media/chars.json and render #grid and #moves. Do not remove #grid, #moves, or that <script>.
- Keep everything mobile-friendly and accessible (aria, focus states, contrast).

Edit the files in place with your file tools. This is autonomous and ships straight to production, so make it correct and complete. End by stating, in one line, the feature you shipped."

cd "$REPO" && pi --model claude-sonnet-5 -p "$PROMPT" </dev/null 2>&1 | tail -6

# --- safety gate ---
CHANGED=$(git diff --name-only; git ls-files --others --exclude-standard site/)
if [ -z "$CHANGED" ]; then
  echo "no change this run (pi declined)"; exit 0
fi
# forbidden: media/ or any json touched
if echo "$CHANGED" | grep -qE '(^|/)site/media/|\.json$'; then
  echo "VIOLATION: touched media/ or json -> hard revert, no push"
  git checkout -- site 2>/dev/null; git clean -fdq site 2>/dev/null; exit 1
fi
# data contract must survive
if ! grep -q "media/index.json" site/index.html || ! grep -q "media/chars.json" site/index.html || ! grep -q '"grid"' site/index.html; then
  echo "VALIDATION FAILED: data loader broken -> hard revert, no push"
  rm -rf site && cp -r /tmp/rigfx.before site; exit 1
fi
# ensure the roadmap marker landed (append to index.html if pi forgot but did real work)
if [ -n "$NEXT_NAME" ] && ! grep -rq "rigfx-feature:${NEXT_NAME}" site/ 2>/dev/null; then
  echo "<!-- rigfx-feature:${NEXT_NAME} shipped -->" >> site/index.html
fi

git add -A site
LABEL="${NEXT_NAME:-new-feature}"
git -c user.name=balmacefa -c user.email=8296124+balmacefa@users.noreply.github.com \
  commit -q -m "feat(ui): ship ${LABEL} (auto via n8n+pi)"
git push -q "$AUTH" HEAD:main
echo "== pushed to main: ${LABEL} =="

GW=$(ip route | awk '/default/{print $3}' | head -1)
curl -s -X POST -o /dev/null -w 'coolify deploy HTTP %{http_code}\n' \
  -H "Authorization: Bearer ${COOLIFY_TOKEN}" \
  "http://${GW}:8000/api/v1/deploy?uuid=${APP_UUID}&force=false"
echo "== done (live): ${LABEL} =="
