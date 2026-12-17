FROM node:20-alpine AS builder

WORKDIR /app

COPY package.json ./
RUN npm install

ARG VITE_APP_VERSION=1.0.0
ENV VITE_APP_VERSION=${VITE_APP_VERSION}

COPY index.html vite.config.js ./
COPY src ./src
RUN npm run build

FROM nginx:1.27-alpine

COPY --from=builder /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
