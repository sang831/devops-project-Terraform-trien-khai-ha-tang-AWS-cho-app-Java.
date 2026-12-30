# Multi-stage build: Maven build -> runtime JRE gọn nhẹ, chạy user non-root, EXPOSE 4040
FROM maven:3.9.4-eclipse-temurin-21-alpine AS build
WORKDIR /app

COPY pom.xml .
RUN mvn dependency:go-offline -B -ntp

# Copy source code và đóng gói executable WAR
COPY src ./src
RUN mvn package -DskipTests -B -ntp

FROM eclipse-temurin:21-jre-alpine
WORKDIR /app

# Tạo group và user non-root (chuẩn Alpine)
RUN addgroup -S appgroup && adduser -S appuser -G appgroup

COPY --from=build --chown=appuser:appgroup /app/target/*.war /app/app.war
USER appuser

EXPOSE 4040

ENV JAVA_OPTS="-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0"
ENV SERVER_PORT=4040

HEALTHCHECK --interval=30s --timeout=5s --start-period=40s --retries=3 \
  CMD wget -qO- http://localhost:4040/actuator/health | grep -q '"status":"UP"' || exit 1

ENTRYPOINT ["sh", "-c", "exec java $JAVA_OPTS -jar /app/app.war"]
