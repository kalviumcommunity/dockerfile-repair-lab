FROM node:20-alpine

# Copy files first, then change directory

WORKDIR /app

COPY package*.json ./

# Broken dependency installation
RUN npm install

# Copying a folder that doesn't exist in the project
COPY . .

EXPOSE 8080

# Incorrect startup command
CMD ["npm", "start"]
