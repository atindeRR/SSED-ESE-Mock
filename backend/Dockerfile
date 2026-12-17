FROM node:20-alpine

WORKDIR /app

ENV NODE_ENV=production \
    PORT=3000

# Install production dependencies (no lockfile in starter repo, so use npm install)
COPY package.json ./
RUN npm install --omit=dev

# Copy backend source code
COPY src ./src

# Run as non-root user
USER node

EXPOSE 3000

CMD ["npm", "start"]
