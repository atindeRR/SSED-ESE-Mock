FROM node:22-alpine AS build
WORKDIR /app
COPY package.json .
RUN npm install --no-audit --no-fund
COPY . .
ARG VERSION=1.0.0
RUN sed -i "s/DOCKER HANDS-ON PROJECT/TaskFlow release $VERSION/" src/main.jsx && npm run build
FROM nginx:1.28-alpine
COPY --from=build /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
EXPOSE 80
