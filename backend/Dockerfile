
# Use Node.js 24 Alpine Linux as the base image
FROM node:24-alpine

# Set working directory inside the container
WORKDIR /app

# Copy package configuration
COPY package.json ./

# Install application dependencies
RUN npm install --omit=dev

# Copy backend source code
COPY src/ ./src/
COPY db/ ./db/

# Application listens on port 3000
EXPOSE 3000

# Start the backend server
CMD ["npm", "start"]
