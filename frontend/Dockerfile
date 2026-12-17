FROM node:20-alpine AS builder

WORKDIR /app

COPY package.json ./
RUN npm install

COPY index.html vite.config.js ./
COPY src ./src
RUN npm run build

FROM nginx:1.27-alpine

ENV BACKEND_HOST=backend
ENV BACKEND_PORT=3000

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/dist /usr/share/nginx/html

RUN printf '#!/bin/sh\nset -e\nif [ "$BACKEND_HOST" != "backend" ] || [ "$BACKEND_PORT" != "3000" ]; then\n  sed -i "s|http://backend:3000|http://${BACKEND_HOST}:${BACKEND_PORT}|g" /etc/nginx/conf.d/default.conf\nfi\n' > /docker-entrypoint.d/40-set-backend-upstream.sh \
  && chmod +x /docker-entrypoint.d/40-set-backend-upstream.sh

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
