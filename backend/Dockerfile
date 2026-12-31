FROM node:24.24.0-bookworm-slim AS base
WORKDIR /app
COPY package.json package-lock.json ./

FROM base AS builder
RUN --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    apt-get update && apt-get install -y --no-install-recommends libssl3
RUN --mount=type=cache,target=/root/.npm npm ci --no-audit --no-fund
COPY nest-cli.json tsconfig.json tsconfig.build.json ./
COPY prisma.config.ts ./
COPY prisma/schema.prisma ./prisma/
COPY src ./src
RUN npm run build && test -s dist/main.js && test -s dist/generated/prisma/client.js

FROM base AS dependencies
# npm also resolves the CLI and TypeScript as optional peers of Prisma Client.
RUN --mount=type=cache,target=/root/.npm npm ci --omit=dev --omit=optional --no-audit --no-fund \
    && test ! -d node_modules/prisma && test ! -d node_modules/typescript

FROM node:24.24.0-bookworm-slim AS runtime
WORKDIR /app
ARG BUILD_INPUTS=manual
LABEL io.moment.build-inputs=$BUILD_INPUTS
ENV NODE_ENV=production
COPY --from=dependencies /app/node_modules ./node_modules
COPY --from=builder /app/dist ./dist
COPY package.json ./
USER node
EXPOSE 3000
CMD ["node", "dist/main.js"]
