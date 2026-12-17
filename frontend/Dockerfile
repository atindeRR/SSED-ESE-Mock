FROM node:22-alpine AS build
WORKDIR /app
COPY package.json ./
RUN npm install --no-package-lock
COPY . .
ARG VITE_RELEASE_LABEL=
RUN VITE_RELEASE_LABEL="$VITE_RELEASE_LABEL" npm run build

FROM nginx:1.28-alpine
ENV TASKFLOW_BACKEND=backend:3000 \
    NGINX_ENVSUBST_FILTER='^(TASKFLOW_BACKEND|NGINX_LOCAL_RESOLVERS)$' \
    NGINX_ENTRYPOINT_LOCAL_RESOLVERS=1
COPY nginx.conf /etc/nginx/templates/default.conf.template
COPY --from=build /app/dist /usr/share/nginx/html
EXPOSE 80
