#!/bin/bash
# rigfx game grower -- FULLY AUTONOMOUS. pi extends site/game.html (a browser game
# that reuses the generated character GIFs). Ships ONE SUBSTANTIAL feature per run ->
# push main -> deploy. Only touches site/game.html so it never conflicts with other crons.
set -e
REPO=/home/node/.n8n/rigfx-work
APP_UUID=dwsxygvv4inbdfodvfnsn1zm
cd "$REPO"
AUTH="https://x-access-token:${GITHUB_TOKEN}@github.com/balmacefa/rigfx.git"

echo "== sync main =="
git fetch -q "$AUTH" main
git checkout -q -B main FETCH_HEAD
[ -f site/game.html ] && cp site/game.html /tmp/game.before.html || echo "(no game yet)"

echo "== ask pi to grow the game =="
PROMPT='You are a senior game developer working in this git repo for rigfx. The file site/game.html is a single-file browser game ("rigfx arena") that reuses the pixel-art character animations in site/media/ (GIFs named <char>-<move>.gif; character list in site/media/chars.json; moves: sword-combo, fireball-throw, ice-lance-throw, lightning-call, meteor-call, ground-pound, rocket-launcher, holy-smite, dash-strike, earth-stomp, arrow-shot, pistol-shots).
Ship ONE SUBSTANTIAL feature this run that makes the game meaningfully MORE fun and alive -- be ambitious, not timid. Good directions: a real combat/damage system, enemy waves or a boss, character picker + roster, progression (levels/score/leaderboard in localStorage), special moves/combos/crit/blocking, pickups/power-ups, juice (screen shake, hit flashes, particles via canvas/CSS), WebAudio sound, a HUD, or a new game mode. You MAY significantly extend the file to do it well.
HARD CONSTRAINTS (breaking these reverts the run): keep it a SINGLE self-contained file (inline CSS/JS, no external deps/build); keep loading characters from media/chars.json and using media/<char>-<move>.gif so new auto-generated characters keep working; keep the back link to "/"; do NOT touch any other file. End by stating, in one line, the feature you shipped.'
cd "$REPO" && pi --model claude-sonnet-5 -p "$PROMPT" </dev/null | tail -6

# safety: must stay a working single file that still uses the roster
if ! grep -q "chars.json" site/game.html || ! grep -q "media/" site/game.html; then
  echo "VALIDATION FAILED -> revert, no push"; [ -f /tmp/game.before.html ] && cp /tmp/game.before.html site/game.html; exit 1
fi
if git diff --quiet -- site/game.html; then echo "no game change this run"; exit 0; fi

git add site/game.html
git -c user.name=balmacefa -c user.email=8296124+balmacefa@users.noreply.github.com commit -q -m "game: grow rigfx arena (auto via n8n+pi)"
git push -q "$AUTH" HEAD:main || { echo "push race, retry"; git fetch -q "$AUTH" main; git rebase -q FETCH_HEAD || git rebase --abort; git push -q "$AUTH" HEAD:main; }
echo "== pushed to main =="

GW=$(ip route | awk '/default/{print $3}' | head -1)
curl -s -X POST -o /dev/null -w 'coolify deploy HTTP %{http_code}\n' -H "Authorization: Bearer ${COOLIFY_TOKEN}" "http://${GW}:8000/api/v1/deploy?uuid=${APP_UUID}&force=false"
echo "== done (live) =="
