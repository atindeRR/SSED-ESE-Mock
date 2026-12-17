# TaskFlow frontend image (React + Vite build served by Nginx)
# --- Stage 1: build the static bundle ---
FROM node:22.12-alpine AS build

WORKDIR /app
ARG VITE_APP_VERSION=1.0.0
ENV VITE_APP_VERSION=${VITE_APP_VERSION}

# No lockfile in this project, so use npm install (not npm ci).
COPY package.json ./
RUN npm install

COPY . .
RUN npm run build

# --- Stage 2: serve with pinned Nginx ---
FROM nginx:1.27.3-alpine AS runtime

# curl is used for container health checks and troubleshooting
RUN apk add --no-cache curl

COPY --from=build /app/dist /usr/share/nginx/html
# The nginx entrypoint processes /etc/nginx/templates/*.template with envsubst
# and writes /etc/nginx/conf.d/default.conf (BACKEND_HOST selects the backend).
COPY nginx.conf /etc/nginx/templates/default.conf.template

ENV BACKEND_HOST=backend

EXPOSE 80

HEALTHCHECK --interval=15s --timeout=3s --start-period=5s --retries=3 \
  CMD curl -fsS http://127.0.0.1/ >/dev/null || exit 1

CMD ["nginx", "-g", "daemon off;"]
