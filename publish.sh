#!/usr/bin/env sh
# Build on the main branch and replace gh-pages with a single commit of dist.
# Does not push. Prints the force-push command for you to run.
set -eu

cd "$(CDPATH= cd -- "$(dirname "$0")" && pwd)"
cd "$(git rev-parse --show-toplevel)"

if [ -n "$(git status --porcelain)" ]; then
  echo "Working tree is not clean. Commit or restore changes before running this script." >&2
  exit 1
fi

main=$(git rev-parse --abbrev-ref origin/HEAD)
main=${main#origin/}

git checkout "$main"
gleam run -m lustre/dev build

if [ ! -f dist/index.html ] || [ ! -f dist/index.js ]; then
  echo "Build output is missing dist/index.html or dist/index.js." >&2
  exit 1
fi

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp -a dist/. "$stage/"
cp .gitignore "$stage/.gitignore"

if git cat-file -e gh-pages:CNAME 2>/dev/null; then
  git cat-file blob gh-pages:CNAME > "$stage/CNAME"
elif git cat-file -e origin/gh-pages:CNAME 2>/dev/null; then
  git cat-file blob origin/gh-pages:CNAME > "$stage/CNAME"
else
  echo "Warning: CNAME was not found. The custom domain may stop working." >&2
fi

# A parentless commit, the non-interactive result of git rebase -i --root.
git -C "$stage" init -b pages
git -C "$stage" add -A
git -C "$stage" commit -m "deploy"

git fetch --no-tags "$stage" "+HEAD:refs/heads/gh-pages"
rm -rf dist

git checkout gh-pages

count=$(git rev-list --count HEAD)
if [ "$count" != "1" ]; then
  echo "gh-pages should have exactly 1 commit, found $count." >&2
  exit 1
fi

echo
echo "Switched to gh-pages. History now has a single commit:"
git log --oneline
echo
echo "When you are ready, force-push manually:"
echo "git push --force origin gh-pages"
