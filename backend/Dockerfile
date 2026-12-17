FROM node:22-alpine AS build
WORKDIR /app
COPY package.json ./
RUN npm install
COPY . .
USER node
EXPOSE 3000
CMD ["npm","start"]
