FROM node:18-alpine

# Copy files first, then change directory

WORKDIR /app

# Broken dependency installation
COPY package.json package-lock.json ./
RUN npm ci

# Copying a folder that doesn't exist in the project
COPY . .

EXPOSE 8080

# Incorrect startup command
CMD ["node", "app.js"]
