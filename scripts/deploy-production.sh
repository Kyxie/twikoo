#!/usr/bin/env bash
set -euo pipefail

# A shallow checkout can omit tags. Read the branch and tags together.
check_release() {
  local refs
  refs="$(git ls-remote origin refs/heads/main 'refs/tags/v*.*.*')" || exit 1
  if ! awk -v sha="$WORKERS_CI_COMMIT_SHA" '
    $1 == sha && $2 == "refs/heads/main" { head = 1 }
    $1 == sha && $2 ~ /^refs\/tags\/v[0-9]+\.[0-9]+\.[0-9]+$/ { tag = 1 }
    END { exit !(head && tag) }
  ' <<< "$refs"; then
    echo 'No release tag on this revision at the tip of main. Skipping deployment.'
    exit 0
  fi
}

if [[ $# == 0 ]]; then
  if [[ "${WORKERS_CI:-}" != 1 || "${WORKERS_CI_BRANCH:-}" != main ||
        ! "${WORKERS_CI_COMMIT_SHA:-}" =~ ^[a-f0-9]{40}$ ||
        "$(git rev-parse HEAD)" != "$WORKERS_CI_COMMIT_SHA" ]]; then
    echo 'Use Workers Builds on main, or pnpm verify for a local check.' >&2
    exit 1
  fi
  check_release
elif [[ $# != 1 || "$1" != --check ]]; then
  exit 2
fi

# Exercise the D1 and client packages without requiring a MongoDB service.
targets=(--filter 'twikoo...' --filter '@twikoojs/cloudflare...')
pnpm -r "${targets[@]}" run build
pnpm exec eslint packages/{client,shared,server-common,server-cloudflare}
pnpm -r "${targets[@]}" run typecheck
pnpm exec vitest run --project twikoo --project @twikoojs/shared \
  --project @twikoojs/common --project @twikoojs/cloudflare \
  --exclude '**/mongo.test.ts' --exclude '**/mongo-contract.test.ts' --maxWorkers=2
wrangler=(pnpm dlx wrangler@4.140.0 deploy --config wrangler.toml)
"${wrangler[@]}" --dry-run
if [[ $# == 0 ]]; then
  check_release
  "${wrangler[@]}"
fi
