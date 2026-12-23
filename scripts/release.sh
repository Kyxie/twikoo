#!/usr/bin/env bash
set -euo pipefail

bump="${1:-patch}"
if [[ $# -gt 1 || ! "$bump" =~ ^(patch|minor|major)$ ]]; then
  echo 'Use pnpm release, pnpm minor, or pnpm major.' >&2
  exit 2
fi

if [[ "$(git config user.name || true)" != Kyxie ||
      "$(git config user.email || true)" != kyriexie@outlook.com ]]; then
  echo 'Check the repository Git identity before releasing.' >&2
  exit 1
fi

if [[ "$(git symbolic-ref --quiet --short HEAD || true)" != main ]]; then
  echo 'Switch to main before releasing.' >&2
  exit 1
fi

working_tree="$(git status --porcelain)"
if [[ -n "$working_tree" ]]; then
  echo 'Commit or remove working tree changes before releasing.' >&2
  exit 1
fi

case "$(git remote get-url --push origin)" in
  https://github.com/Kyxie/twikoo|https://github.com/Kyxie/twikoo.git|git@github.com:Kyxie/twikoo.git) ;;
  *) echo "Expected the Kyxie/twikoo fork as origin." >&2; exit 1 ;;
esac

git fetch --quiet --no-tags origin refs/heads/main
if ! git merge-base --is-ancestor FETCH_HEAD HEAD; then
  echo 'Local main is behind or diverged from origin/main. Update it before releasing.' >&2
  exit 1
fi
if [[ "$(git rev-parse FETCH_HEAD)" == "$(git rev-parse HEAD)" ]]; then
  echo 'Workers Builds needs a new main commit. Retry an existing build in Cloudflare.' >&2
  exit 1
fi

# The official upstream has its own tags. Only the fork determines our version.
latest="$(git ls-remote --tags --refs origin 'refs/tags/v*.*.*' |
  sed -nE 's@^.*[[:space:]]refs/tags/(v[0-9]+\.[0-9]+\.[0-9]+)$@\1@p' |
  sort -V | tail -n 1)"
version="${latest:-v0.0.0}"
IFS=. read -r major minor patch <<< "${version#v}"
major=$((10#$major))
minor=$((10#$minor))
patch=$((10#$patch))
case "$bump" in
  patch) patch=$((patch + 1)) ;;
  minor) minor=$((minor + 1)); patch=0 ;;
  major) major=$((major + 1)); minor=0; patch=0 ;;
esac
new_tag="v$major.$minor.$patch"

git tag "$new_tag"
if ! git push --atomic --no-follow-tags origin HEAD:refs/heads/main "refs/tags/$new_tag" >&2; then
  git tag --delete "$new_tag" >/dev/null
  echo 'Release push failed. The local release tag was removed.' >&2
  exit 1
fi

echo "$new_tag"
