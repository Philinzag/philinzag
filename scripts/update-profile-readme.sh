#!/usr/bin/env bash
# Daily update of the GitHub profile README (Philinzag/philinzag), run from WSL.
# Does what the old GitHub Action did: refreshes the stats badges, the years in
# engineering count and the "Last updated" footer, then commits and pushes.
# The In Production list is written by hand and is left alone.
# Needs: git, python3, gh (signed in once with: gh auth login), and git push
# access to the repo over your usual SSH key or gh credentials.
set -euo pipefail

REPO_DIR="${REPO_DIR:-$HOME/philinzag-profile}"
REPO_URL="${REPO_URL:-git@github.com:Philinzag/philinzag.git}"
LOG="${LOG:-$HOME/.local/state/profile-readme.log}"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1
echo "== $(date -u '+%Y-%m-%d %H:%M:%S') UTC =="

if [ ! -d "$REPO_DIR/.git" ]; then
  git clone "$REPO_URL" "$REPO_DIR"
fi
cd "$REPO_DIR"
git checkout main
git pull --ff-only

YEAR=$(date -u +%Y)
gh api graphql \
  -F from="${YEAR}-01-01T00:00:00Z" \
  -F to="${YEAR}-12-31T23:59:59Z" \
  -f query='
    query($from: DateTime!, $to: DateTime!) {
      viewer {
        contributionsCollection(from: $from, to: $to) {
          totalCommitContributions
          restrictedContributionsCount
        }
        pullRequests(states: [OPEN, MERGED, CLOSED]) { totalCount }
        issues(states: [OPEN, CLOSED]) { totalCount }
        starredRepositories { totalCount }
        repositories(privacy: PUBLIC, ownerAffiliations: OWNER, isFork: false) { totalCount }
      }
    }' > /tmp/profile-stats.json

python3 - /tmp/profile-stats.json README.md <<'PY'
import json, re, sys
from datetime import datetime, timezone
stats_path, readme_path = sys.argv[1], sys.argv[2]
d = json.load(open(stats_path, encoding="utf-8"))["data"]["viewer"]
cc = d["contributionsCollection"]
now = datetime.now(timezone.utc)
def fmt(n): return f"{n:,}".replace(",", "%2C")
badges = [
    (f"{now.year}%20Commits", fmt(cc["totalCommitContributions"] + cc["restrictedContributionsCount"]), "git"),
    ("Total%20PRs", fmt(d["pullRequests"]["totalCount"]), "github"),
    ("Total%20Issues", fmt(d["issues"]["totalCount"]), "githubissues"),
    ("Public%20Repos", fmt(d["repositories"]["totalCount"]), "github"),
    ("Stars%20Given", fmt(d["starredRepositories"]["totalCount"]), "starship"),
]
imgs = "\n".join(
    f' <img src="https://img.shields.io/badge/{l}-{v}-22D3EE?style=for-the-badge&logo={g}&logoColor=white" alt="{l}: {v}" />'
    for l, v, g in badges)
block = ("<!-- STATS:START -->\n<p align=\"center\">\n" + imgs + "\n</p>\n"
         "<p align=\"center\"><sub><em>Includes private contributions. Auto-updated daily.</em></sub></p>\n"
         "<!-- STATS:END -->")
s = open(readme_path, encoding="utf-8").read()
s = re.sub(r"<!-- STATS:START -->.*?<!-- STATS:END -->", lambda m: block, s, flags=re.S)
s = re.sub(r"(\d{1,2})(%2B\+years\+in\+engineering)", lambda m: f"{now.year - 2013}{m.group(2)}", s)
s = re.sub(r"<!-- LAST_UPDATED:START -->.*?<!-- LAST_UPDATED:END -->",
           lambda m: f"<!-- LAST_UPDATED:START -->Last updated: {now.strftime('%B %Y')}<!-- LAST_UPDATED:END -->", s, flags=re.S)
open(readme_path, "w", encoding="utf-8").write(s)
PY

if git diff --quiet README.md; then
  echo "No changes."
  exit 0
fi
git add README.md
git commit -m "chore(readme): daily profile update from WSL"
git push
echo "Pushed."
