FROM node:18-alpine

WORKDIR /app

COPY package*.json ./
RUN npm ci --omit=dev

COPY app.js ./
COPY public ./public
COPY src ./src

EXPOSE 8080

CMD ["npm", "start"]
