# Stage 1: Build React + Vite production bundle
FROM node:20-alpine AS builder

WORKDIR /app

# Install dependencies (no lockfile in starter repo, so use npm install)
COPY package.json ./
RUN npm install

# Copy source and build production assets
COPY index.html vite.config.js ./
COPY src ./src
RUN npm run build

# Stage 2: Serve production build with Nginx
FROM nginx:1.27-alpine

# Default backend upstream for Docker Compose (overridden in Kubernetes via env)
ENV BACKEND_HOST=backend \
    BACKEND_PORT=3000

COPY --from=builder /app/dist /usr/share/nginx/html
COPY nginx.conf.template /etc/nginx/templates/default.conf.template

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
