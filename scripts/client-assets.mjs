import { createHash } from "node:crypto";
import { copyFile, mkdir, readdir, readFile, rm, writeFile } from "node:fs/promises";

const version = process.argv[2];
if (!/^v\d+\.\d+\.\d+$/.test(version)) throw new Error("Expected a release tag.");

const source = "packages/client/dist";
const output = "dist/public";
const directory = `${output}/client/${version}`;
const runtime = await readFile(`${source}/twikoo.min.js`);
if (!runtime.length) throw new Error("Empty Twikoo browser build.");
const integrity = "sha384-" + createHash("sha384").update(runtime).digest("base64");

// Publish only the browser bundle, license and lazy languages for this release.
await rm(output, { recursive: true, force: true });
await mkdir(`${directory}/locales`, { recursive: true });
await writeFile(`${directory}/twikoo.min.js`, runtime);
await copyFile("LICENSE", `${directory}/LICENSE`);
for (const file of await readdir("packages/client/src/i18n/locales")) {
  if (!file.endsWith(".json") || ["_keys.json", "zh-CN.json", "en.json"].includes(file)) continue;
  const name = file.replace(/\.json$/, ".js");
  await copyFile(`${source}/locales/${name}`, `${directory}/locales/${name}`);
}
await writeFile(`${output}/client/manifest.json`, JSON.stringify({ version, integrity }) + "\n");
await writeFile(
  `${output}/_headers`,
  `/client/*
  Access-Control-Allow-Origin: *
  X-Content-Type-Options: nosniff
/client/manifest.json
  Cache-Control: no-store
/client/${version}/*
  Cache-Control: public, max-age=31536000, immutable
`,
);
