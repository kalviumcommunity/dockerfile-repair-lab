FROM node:18-alpine

WORKDIR /usr/src/app

# Copy package files first to optimize caching
COPY package*.json ./

# Install dependencies properly
RUN npm install

# Copy application source code
COPY . .

EXPOSE 8080

# Correct startup command
CMD ["npm", "start"]
