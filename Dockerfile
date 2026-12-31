# ------------------------------------------------------------
# fedi-chess - Multi-stage build for castling.club
# ------------------------------------------------------------

# ============================================================
# Stage 1: Build
# ============================================================
FROM node:26-trixie@sha256:92161bd46fb90ae229ff170d73c37f231bb152f52d2264b72b8ac5d00c760f21 AS build

# Defaults are important for CI builds (GitHub Actions)
ARG CHESS_REPO_URL="https://github.com/stephank/castling.club.git"
ARG CHESS_REPO_REF="9425d14be5c78941fbb4d5efecda6ee4dff34eb9"

RUN apt-get update && apt-get install -y --no-install-recommends \
    git ca-certificates openssl python3 build-essential \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /src
COPY fetch-upstream.sh /usr/local/bin/fetch-upstream.sh
RUN sh /usr/local/bin/fetch-upstream.sh "${CHESS_REPO_URL}" "${CHESS_REPO_REF}"

RUN npm ci

RUN npm run build

COPY patch-dependencies.sh /usr/local/bin/patch-dependencies.sh
RUN sh /usr/local/bin/patch-dependencies.sh

# ============================================================
# Stage 2: Runtime
# ============================================================
FROM node:26-trixie@sha256:92161bd46fb90ae229ff170d73c37f231bb152f52d2264b72b8ac5d00c760f21

ARG CHESS_APP_DATA_DIR=/app/data
ARG CONTAINER_PORT=5080

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends \
    bash dumb-init postgresql-client ca-certificates curl linux-libc-dev \
 && rm -rf /var/lib/apt/lists/*

RUN rm -rf /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/corepack \
    /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack \
    /usr/local/bin/yarn /usr/local/bin/yarnpkg /opt/yarn-v*

COPY --from=build /src /app
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

RUN mkdir -p ${CHESS_APP_DATA_DIR} /home/node \
 && chown -R node:node /app /home/node

ENV HOME=/home/node
USER node

EXPOSE ${CONTAINER_PORT}

ENTRYPOINT ["dumb-init", "--"]
CMD ["docker-entrypoint.sh"]
