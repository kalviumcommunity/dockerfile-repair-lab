# Use a lightweight official Node.js base image
FROM node:20-alpine

# Set the working directory
WORKDIR /app

# Copy dependency manifests first to optimize Docker layer caching
COPY package.json package-lock.json ./

# Install application dependencies
RUN npm ci

# Copy remaining application source code
COPY . .

# Expose port 8080
EXPOSE 8080

# Correct startup command matching package.json ("start": "node app.js")
CMD ["npm", "start"]
