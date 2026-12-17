FROM node:22-alpine AS build
WORKDIR /app
COPY package.json ./
RUN npm install
COPY . .
RUN npm run build
ARG VERSION=1.0.0
RUN if [ "$VERSION" = "2.0.0" ]; then sed -i 's|<body>|<body><div style="background:teal;color:white;text-align:center">TaskFlow 2.0</div>|' dist/index.html; fi
FROM nginx:1.28-alpine
COPY --from=build /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
EXPOSE 80
