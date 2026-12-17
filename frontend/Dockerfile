FROM node:20.17-alpine AS build
WORKDIR /app
COPY package.json .
RUN npm install --no-audit
COPY . .
ARG VERSION=1.0.0
RUN sed -i "s|</body>|<footer>TaskFlow v${VERSION}</footer></body>|" index.html && npm run build
FROM nginxinc/nginx-unprivileged:1.27-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist /usr/share/nginx/html
EXPOSE 80
