FROM node:18

# Copy files first, then change directory

WORKDIR /app

# Broken dependency installation
COPY package*.json ./
RUN npm install
COPY . .

EXPOSE 8080

# Incorrect startup command
CMD ["npm", "start"]