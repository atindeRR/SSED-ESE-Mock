FROM node:20.18-alpine AS builder

WORKDIR /app

COPY package.json ./
RUN npm install

COPY index.html vite.config.js ./
COPY src ./src
RUN npm run build

FROM nginx:1.27-alpine

COPY --from=builder /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY docker-entrypoint.d/15-configure-upstream.sh /docker-entrypoint.d/15-configure-upstream.sh
RUN sed -i 's/\r$//' /docker-entrypoint.d/15-configure-upstream.sh && chmod +x /docker-entrypoint.d/15-configure-upstream.sh

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
