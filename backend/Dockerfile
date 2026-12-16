FROM node:20.18-alpine
ENV NODE_ENV=production
WORKDIR /app
COPY package.json ./
RUN npm install --omit=dev && npm cache clean --force
COPY src ./src
COPY db ./db
EXPOSE 3000
USER node
CMD ["node", "src/server.js"]
