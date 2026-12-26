# fedi-chess

Dockerized build of a federated chess server based on
[castling.club](https://github.com/stephank/castling.club).

This repository provides a reproducible container image tailored for
**Infinito.Nexus** deployments.

---

## ♟ About

`fedi-chess` builds and packages the federated chess server originally
developed by Stephan Köhler (GitHub: stephank) under the project:

→ https://github.com/stephank/castling.club

The upstream project implements a decentralized chess server using the
ActivityPub protocol, allowing games to federate across the Fediverse.

This repository does **not** reimplement the application.
It provides:

- A Docker image built from one fixed castling.club commit
- npm builds from the upstream lockfile, with known vulnerabilities in
  production dependencies patched
- Production-ready runtime configuration
- PostgreSQL integration
- Compatibility with Infinito.Nexus orchestration

---

## ⬆️ Upgrading the local database

PostgreSQL does not read the data of another major version. A local stack that
ran with PostgreSQL 18 therefore keeps restarting its `postgres` container after
the update to 19, and its log names `/var/lib/postgresql/18/docker`. The data
stays as it is.

The volume is named after the folder of the checkout, here `fedi-chess`. To
carry the games over, dump them with the old server and load them into the new
one. First start the old server on the volume:

```bash
docker compose down
docker run -d --rm --name pg18 -v fedi-chess_postgres_data:/var/lib/postgresql postgres:18-alpine
```

Repeat this until it reports that the server accepts connections:

```bash
docker exec pg18 pg_isready -h 127.0.0.1
```

Dump the games and stop the old server:

```bash
docker exec pg18 pg_dump -U chess -d chess -f /tmp/fedi-chess.sql &&
  docker cp pg18:/tmp/fedi-chess.sql ~/fedi-chess.sql
docker stop pg18
```

Check that `~/fedi-chess.sql` holds your games. Only then remove the old volume
and load the dump, and do not repeat the dump after this point. If `.env` is
missing after the update, create it again with `cp env.example .env`.

```bash
test -s ~/fedi-chess.sql &&
  docker volume rm -f fedi-chess_postgres_data &&
  docker compose up -d --wait postgres &&
  docker compose exec -T postgres psql -U chess -d chess -v ON_ERROR_STOP=1 --single-transaction < ~/fedi-chess.sql &&
  mv ~/fedi-chess.sql ~/fedi-chess.loaded.sql &&
  docker compose up -d
```

If a step fails, run `docker compose down` and paste the block again. A loaded
dump is renamed, so pasting the block once more removes nothing.

To drop the local games instead, run only `docker compose down` and
`docker volume rm fedi-chess_postgres_data`. Do not use `make clean` for this:
it also removes the volume that holds the signing key.

---

## 📌 Upstream version

The image is built from the castling.club commit that `CHESS_REPO_REF` in the
`Dockerfile` names. The build accepts a full commit id only. To update, list the
newest upstream commit, write its id into that line and commit the change:

```bash
git ls-remote https://github.com/stephank/castling.club.git main
```

---

## 🧩 Purpose

This image was written specifically for integration into:

**Infinito.Nexus**  
https://github.com/kevinveenbirkenbach/infinito-nexus

The goal is to:

- Avoid on-host builds
- Ensure reproducible deployments
- Provide clean CI/CD integration
- Enable GHCR image publishing
- Standardize runtime behavior

---

## 🚀 Usage

```bash
cp env.example .env
make build
make up
````

The service will be available on:

[http://localhost:5080](http://localhost:5080)

---

## 🔐 Upstream Credits

Original software:

**castling.club**
Author: Stephan Köhler
GitHub: [https://github.com/stephank/castling.club](https://github.com/stephank/castling.club)

This repository builds upon that work and does not replace or modify
the upstream project beyond containerization and deployment concerns.

---

## 📜 License

This repository is licensed under the MIT License.

The upstream project (castling.club) retains its original license.
Please consult the upstream repository for its licensing terms.
