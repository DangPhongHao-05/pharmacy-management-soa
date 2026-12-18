# Stage 1: Build Flutter Web
FROM ghcr.io/cirruslabs/flutter:stable AS build
WORKDIR /app

# Cho phép truyền URL các backend service lúc build (Flutter Web đọc từ --dart-define)
ARG AUTH_BASE_URL=http://localhost:8080
ARG CORE_BASE_URL=http://localhost:5000
ARG SALES_BASE_URL=http://localhost:3000
ARG REPORTING_BASE_URL=http://localhost:4000

COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get

COPY . ./
RUN flutter build web --release \
  --dart-define=AUTH_BASE_URL=${AUTH_BASE_URL} \
  --dart-define=CORE_BASE_URL=${CORE_BASE_URL} \
  --dart-define=SALES_BASE_URL=${SALES_BASE_URL} \
  --dart-define=REPORTING_BASE_URL=${REPORTING_BASE_URL}

# Stage 2: Serve bằng Nginx
FROM nginx:alpine AS final
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/build/web /usr/share/nginx/html

EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
