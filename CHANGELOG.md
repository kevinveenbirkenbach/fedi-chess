# Changelog

## [Unreleased]

Changed:

* Compose: PostgreSQL 19. A local volume created with PostgreSQL 18 is not
  migrated and the new server does not start on it, the data stays as it is.
  The README tells how to carry it over.
* Setup: `.env` is no longer part of the repository. Updating a checkout deletes
  an unchanged `.env` and stops on a changed one. Copy your `.env` aside, run
  `git checkout .env`, update and copy it back. Copy it aside before you check
  out 1.2.3 or older too, because git overwrites it there without asking.
* Release: each image is scanned before it is published. A critical finding that
  has a fix stops the release.

## [1.2.3] - 2026-12-26

Changed:

* Base image: Node 26 on a newer build of the same release line
* Workflows: newer actions for login, scorecard, dependency review, CodeQL

Fixed:

* Build: security fixes install at once, also those published only days ago

Contributors:

* [Kevin Veen-Birkenbach](https://veen.world): image build, workflows

## [1.2.2] - 2026-10-06

* The build now patches only production dependencies with a known
  vulnerability instead of updating all of them.

## [1.2.1] - 2026-10-06

* The runtime image now ships production dependencies updated within their
  version ranges and no longer contains development dependencies. This
  resolves the known vulnerabilities in undici, qs, js-yaml and brace-expansion.

## [1.2.0] - 2026-10-06

* Moved the base image from Node 24 to Node 26 and pinned it by digest.
* The image is now built with npm from the upstream package-lock.json instead
  of Yarn. Node 25 and later no longer ship Corepack, which broke the build.
* The runtime image no longer contains npm, npx, Corepack or Yarn. The
  entrypoint starts the migration and the server directly with Node.
* The Compose file now uses Postgres 18 and mounts its volume at
  /var/lib/postgresql. A local volume created with Postgres 16 is not migrated.
* Updated the GitHub Actions used by the workflows and aligned all parts of the
  CodeQL action on one version.
* Dependabot now updates the parts of the CodeQL action together.

## [1.1.0] - 2026-10-06

* Moved the base image from Node 20 on Debian bullseye to Node 24 on Debian
  trixie. Debian bullseye reached end of life and the old base no longer built.
* Images are now published for amd64 and arm64, each built on a native runner.
* A release publishes the image under its version tag. The latest tag follows
  the highest version and is no longer overwritten by ordinary pushes.
* Removed the build arguments CHESS_IMAGE and CHESS_VERSION. The base image is
  now fixed in the Dockerfile.
* Dependabot now updates the GitHub Actions, the base image and the Compose
  images.
* Added CodeQL, OpenSSF Scorecard, a Trivy image scan, dependency review and a
  security policy.

## [1.0.1] - 2026-02-11

* Refine CI workflow to prevent duplicate builds, add concurrency control, and harden Dockerfile defaults for reliable GHCR publishing.


## [1.0.0] - 2026-02-11

* 🥳 Official Release

