# Use a valid and lightweight base image
FROM node:18-alpine

# Set working directory before copying files
WORKDIR /usr/src/app

# Copy dependency manifests first to leverage Docker layer caching
COPY package*.json ./

# Install dependencies cleanly
RUN npm install

# Copy application source code
COPY . .

# Expose application port
EXPOSE 8080

# Run the correct startup command
CMD ["npm", "start"]
