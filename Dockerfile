# ---- Stage 1: build (Gradle + JDK, discarded after build) ----
FROM gradle:8.12-jdk17 AS build
WORKDIR /app

# Copy build files first so dependency layer caches across source changes
COPY build.gradle settings.gradle ./
RUN gradle dependencies --no-daemon

# Source changes here don't invalidate the cached dependencies layer above
COPY src/ src/
RUN gradle bootJar --no-daemon -x test

# ---- Stage 2: runtime (JRE only — this is the image that ships) ----
FROM eclipse-temurin:17-jre
WORKDIR /app
# Pull just the fat jar out of the build stage; everything else is dropped
COPY --from=build /app/build/libs/*.jar app.jar
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
