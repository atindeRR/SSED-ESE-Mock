FROM node:20-alpine AS builder

WORKDIR /app

COPY package.json ./
RUN npm install

COPY index.html vite.config.js ./
COPY src ./src
RUN npm run build

FROM nginx:1.27-alpine

RUN apk add --no-cache curl \
 && printf '#!/bin/sh\nTARGET_HOST="${BACKEND_HOST:-backend}"\nif [ -n "$BACKEND_HOST" ]; then\n  sed -i "s|backend:3000|${BACKEND_HOST}:3000|g" /etc/nginx/conf.d/default.conf\nfi\nif ! getent hosts "$TARGET_HOST" >/dev/null 2>&1; then\n  echo "127.0.0.1 $TARGET_HOST" >> /etc/hosts\nfi\n' > /docker-entrypoint.d/10-backend-host.sh \
 && chmod +x /docker-entrypoint.d/10-backend-host.sh

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/dist /usr/share/nginx/html

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
