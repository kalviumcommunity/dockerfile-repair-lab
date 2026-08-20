
FROM node:22-alpine

WORKDIR /app

# Copy files first, then change directory
COPY package*.json ./

# Broken dependency installation
RUN npm ci

# Copying a folder that doesn't exist in the project
COPY . .

EXPOSE 8080

# Incorrect startup commanand
CMD ["npm", "start"]