import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";
import { createServer } from "node:http";
import { join } from "node:path";

const directory = process.argv[2];
const releases = readFileSync(join(directory, "releases"), "utf8")
  .trim()
  .split("\n")
  .map((line) => {
    const [name, version, ageInDays, dependency] = line.split(" ");
    const tarball = `${name.replace("@", "").replace("/", "-")}-${version}.tgz`;
    const bytes = readFileSync(join(directory, tarball));
    return {
      name,
      version,
      published: new Date(Date.now() - ageInDays * 86400000).toISOString(),
      dependencies: dependency ? Object.fromEntries([dependency.split("@")]) : {},
      tarball,
      integrity: `sha512-${createHash("sha512").update(bytes).digest("base64")}`,
    };
  });

function packument(name, origin) {
  const own = releases.filter((release) => release.name === name);
  if (own.length === 0) return undefined;
  return {
    name,
    "dist-tags": { latest: own.at(-1).version },
    time: Object.fromEntries(own.map((release) => [release.version, release.published])),
    versions: Object.fromEntries(
      own.map((release) => [
        release.version,
        {
          name,
          version: release.version,
          dependencies: release.dependencies,
          dist: { tarball: `${origin}/-/${release.tarball}`, integrity: release.integrity },
        },
      ]),
    ),
  };
}

const advisories = Object.fromEntries(
  readFileSync(join(directory, "advisories"), "utf8")
    .trim()
    .split("\n")
    .map((line, id) => {
      const [name, range] = line.split(" ");
      return [name, [{ id, title: `flaw in ${name}`, severity: "high", vulnerable_versions: range }]];
    }),
);

const server = createServer((request, response) => {
  const origin = `http://${request.headers.host}`;
  const path = decodeURIComponent(request.url);
  if (path === "/-/npm/v1/security/advisories/bulk") {
    request.resume().on("end", () => response.end(JSON.stringify(advisories)));
    return;
  }
  const release = releases.find((candidate) => path === `/-/${candidate.tarball}`);
  if (release) {
    response.end(readFileSync(join(directory, release.tarball)));
    return;
  }
  const document = packument(path.slice(1), origin);
  if (!document) {
    response.writeHead(404).end();
    return;
  }
  response.end(JSON.stringify(document));
});

server.listen(0, "127.0.0.1", () => console.log(server.address().port));
