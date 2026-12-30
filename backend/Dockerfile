FROM node:24.24.0-bookworm-slim AS base
WORKDIR /app
COPY package.json package-lock.json ./

FROM base AS builder
RUN --mount=type=cache,target=/root/.npm npm ci --no-audit --no-fund
COPY nest-cli.json tsconfig*.json ./
COPY src ./src
RUN npm run build && test -s dist/main.js

FROM base AS dependencies
RUN --mount=type=cache,target=/root/.npm npm ci --omit=dev --no-audit --no-fund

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
