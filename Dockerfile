# Use lightweight official Node.js base image
FROM node:18-alpine

# Set working directory inside container
WORKDIR /app

# Copy dependency definitions first to optimize layer caching
COPY package*.json ./

# Install production dependencies cleanly using package-lock.json
RUN npm ci --omit=dev

# Copy application source code
COPY . .

# Expose application port
EXPOSE 8080

# Define runtime startup command matching package.json
CMD ["npm", "start"]

