FROM node:18-alpine

WORKDIR /app
ENV NODE_ENV=production

COPY package*.json ./
RUN npm ci --omit=dev

COPY app.js public src ./

EXPOSE 8080

CMD ["npm", "start"]
