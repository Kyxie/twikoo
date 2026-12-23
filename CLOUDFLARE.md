# Kyxie/twikoo releases

The existing `twikoo` Worker serves the comment API. The root `wrangler.toml` binds the existing D1 database. The blog serves a separate, pinned copy of the browser client.

## Workers Builds

Connect the existing Worker to `Kyxie/twikoo` on `main`. Use repository root `/`, disable previews, leave the build command empty and set the deploy command to `pnpm deploy:production`. Select a Workers Builds token that can deploy this Worker and its custom domain. Set `NODE_VERSION=26`, `PNPM_VERSION=12.5.1` and `MONGOMS_DISABLE_POSTINSTALL=1`. Keep runtime secrets in Cloudflare.

## Release

1. Use Node 26 and run `pnpm install --frozen-lockfile`. To bring in upstream changes, run `git fetch --no-tags upstream main` and `git merge --no-commit FETCH_HEAD`. Resolve conflicts and review the fork's custom UI and client API.
2. Run `pnpm verify` for the targeted builds, lint, type checks, D1 and client tests, and a Wrangler dry run. The two MongoDB suites require a separate test database and are excluded from this D1 deployment check.
3. Commit the reviewed changes locally on `main`. Before pushing, run `pnpm release`, `pnpm minor` or `pnpm major`. These commands take the version from the fork's remote tags and push the branch and a lightweight version tag atomically. The first patch is `v0.0.1`. Upstream package versions stay unchanged. Creating a GitHub Release would invoke the upstream publishing workflows.
4. Check the `twikoo` build in Cloudflare. Only the current tagged tip can deploy. Retry a failed build in Cloudflare while the branch tip is unchanged.

## Update the blog client

After the API deployment succeeds, build the client from the same clean commit with `pnpm -r --filter 'twikoo...' run build`. In the blog repository use Node 24, run `pnpm twikoo:import ../twikoo` and `pnpm verify`, then review and commit the vendor changes before running the blog's `pnpm release`. Skip this step for backend-only updates.
