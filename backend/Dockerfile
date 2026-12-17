FROM node:22.13.1-alpine3.21
ENV NODE_ENV=production
WORKDIR /app
COPY package.json ./
RUN npm install --omit=dev --no-audit --no-fund --save-exact
COPY src ./src
EXPOSE 3000
CMD ["npm", "start"]
