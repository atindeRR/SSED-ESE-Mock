FROM node:22.13.1-alpine3.21 AS build
ARG APP_RELEASE=1.0.0
ENV VITE_APP_RELEASE=$APP_RELEASE
WORKDIR /app
COPY package.json ./
RUN npm install --no-audit --no-fund --save-exact
COPY index.html vite.config.js ./
COPY src ./src
RUN npm run build

FROM nginx:1.27.3-alpine3.20
ARG BACKEND_UPSTREAM=backend:3000
COPY nginx.conf /etc/nginx/conf.d/default.conf
RUN sed -i "s|backend:3000|${BACKEND_UPSTREAM}|g" /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist /usr/share/nginx/html
EXPOSE 80
