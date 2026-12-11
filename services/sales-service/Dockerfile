FROM node:22-alpine
WORKDIR /app

# Cài đặt dependencies (chỉ production)
COPY package*.json ./
RUN npm ci --omit=dev

# Copy mã nguồn (bao gồm src/protos/inventory.proto)
COPY src ./src

ENV NODE_ENV=production
EXPOSE 3000

CMD ["node", "src/server.js"]
