# Stage 1: Build the application
FROM eclipse-temurin:21-jdk-alpine AS build
WORKDIR /app

# Copy Gradle wrapper and build configuration first to leverage layer caching
COPY gradle gradle
COPY gradlew build.gradle.kts settings.gradle.kts ./

# Ensure gradlew uses LF line endings and is executable
RUN sed -i 's/\r$//' gradlew && chmod +x gradlew

# Copy source code and build the executable JAR
COPY src src
RUN ./gradlew bootJar --no-daemon -x test \
    && JAR_FILE=$(ls build/libs/*.jar | grep -v '\-plain\.jar$' | head -n 1) \
    && cp "$JAR_FILE" app.jar

# Stage 2: Runtime image
FROM eclipse-temurin:21-jre-alpine
WORKDIR /app

# Run as non-root user
RUN addgroup -S appgroup && adduser -S appuser -G appgroup

COPY --from=build /app/app.jar app.jar
RUN chown appuser:appgroup app.jar
USER appuser

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.jar"]
