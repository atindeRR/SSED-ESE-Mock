# TaskFlow backend image (Express.js, Node.js 22 LTS)
FROM node:22.12-alpine

WORKDIR /app

# Install dependencies first for better layer caching.
# The project has no lockfile, so use npm install (not npm ci).
COPY package.json ./
RUN npm install --omit=dev

COPY src ./src
COPY db ./db

ENV NODE_ENV=production
ENV PORT=3000

EXPOSE 3000

CMD ["node", "src/server.js"]
