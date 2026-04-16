# Generic Node/TS Dockerfile for reproducers.
# Customize the NODE_VERSION arg to match the target repo's requirement.

ARG NODE_VERSION=24

FROM node:${NODE_VERSION}-bookworm-slim

ARG NODE_VERSION=24
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends \
    build-essential python3 git jq >/dev/null

WORKDIR /work

# Copy package manifest first for better layer caching
COPY package*.json pnpm-lock.yaml yarn.lock ./ 2>/dev/null || true

# Install based on lockfile present
RUN if [ -f pnpm-lock.yaml ]; then \
      corepack enable && corepack prepare pnpm@latest --activate && pnpm install; \
    elif [ -f yarn.lock ]; then \
      corepack enable && corepack prepare yarn@stable --activate && yarn install; \
    else \
      npm ci || npm install; \
    fi

COPY . .

CMD ["npm", "start"]
