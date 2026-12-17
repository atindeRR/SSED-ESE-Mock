
# Stage 1: Build React application
FROM node:24-alpine AS builder

# Set working directory
WORKDIR /app

# Copy package configuration
COPY package.json ./

# Install dependencies
RUN npm install

# Copy frontend source code
COPY . .

# Generate production build
RUN npm run build

# Stage 2: Serve application using Nginx
FROM nginx:1.27.5-alpine

# Remove default Nginx website
RUN rm -rf /usr/share/nginx/html/*

# Copy production build from builder stage
COPY --from=builder /app/dist /usr/share/nginx/html

# Copy custom Nginx configuration
COPY --chmod=755 05-set-dns-resolver.envsh /docker-entrypoint.d/05-set-dns-resolver.envsh
COPY default.conf.template /etc/nginx/templates/default.conf.template

# Expose HTTP port
EXPOSE 80

# Start Nginx in foreground
CMD ["nginx", "-g", "daemon off;"]
