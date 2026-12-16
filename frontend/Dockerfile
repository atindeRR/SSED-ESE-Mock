FROM node:20.18-alpine AS build
WORKDIR /app
ARG VITE_APP_VERSION=1.0.0
COPY package.json ./
RUN npm install
COPY index.html vite.config.js ./
COPY src ./src
RUN VITE_APP_VERSION=$VITE_APP_VERSION npm run build

FROM nginx:1.27-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist /usr/share/nginx/html
EXPOSE 80
