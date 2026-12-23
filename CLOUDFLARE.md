# Kyxie/twikoo releases

The existing `twikoo` Worker serves the comment API. The root `wrangler.toml` binds the existing D1 database. Workers Static Assets serves the browser client from the same deployment.

## Workers Builds

Connect the existing Worker to `Kyxie/twikoo` on `main`. Use repository root `/`, disable previews, leave the build command empty and set the deploy command to `pnpm deploy:production`. Select a Workers Builds token that can deploy this Worker and its custom domain. The build image reads Node 26 from .nvmrc and pnpm from package.json. Manage the connection with the blog repository’s backend/cloudflare.mts and pnpm cf:plan or pnpm cf:apply. Keep runtime secrets in Cloudflare.

## Release

1. Use Node 26 and run `pnpm install --frozen-lockfile`. To bring in upstream changes, run `git fetch --no-tags upstream main` and `git merge --no-commit FETCH_HEAD`. Resolve conflicts and review the fork's custom UI and client API.
2. Run `pnpm verify` for the targeted builds, lint, type checks, D1 and client tests, and a Wrangler dry run. The two MongoDB suites require a separate test database and are excluded from this D1 deployment check.
3. Commit the reviewed changes locally on `main`. Before pushing, run `pnpm release`, `pnpm minor` or `pnpm major`. These commands take the version from the fork's remote tags and push the branch and a lightweight version tag atomically. The first patch is `v0.0.1`. Upstream package versions stay unchanged. Do not restore upstream GitHub Actions when merging.
4. Check the `twikoo` build in Cloudflare. Only the current tagged tip can deploy. Retry a failed build in Cloudflare while the branch tip is unchanged.

## Browser client

The deploy script stages the client, MIT license and lazy locales under `dist/public/client/<tag>/`. Local checks use `v0.0.0`. The browser reads `/client/manifest.json` with caching disabled, then loads the immutable versioned script with SHA-384 integrity. Only the current deployment is served. Reload to pick up a new version. No blog release is required for compatible client changes.

For local work, run `pnpm verify` and then `pnpm dlx wrangler@4.140.0 dev --local --config wrangler.toml`. Use the local Worker origin for the blog's development TWIKOO_URL. Keep the production D1 database separate.
