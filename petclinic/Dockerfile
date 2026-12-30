# Optional extra CA certificates (e.g. a corporate proxy doing TLS inspection): put *.pem files in ./certs/
#
# Everything is pinned (base images and the PetClinic commit) so the build is reproducible.
# Dependency versions come from PetClinic's pom.xml (Spring Boot BOM), which is fixed by the commit.

# 1) Fetch the official Spring PetClinic at a fixed commit
FROM alpine:3.25.1 AS source
ARG PETCLINIC_REF=3be767b4d6ebde5e331302c546d31a3e6884737c
COPY certs/ /certs/
RUN cat /certs/*.pem >> /etc/ssl/certs/ca-certificates.crt 2>/dev/null || true
RUN apk add --no-cache git
RUN git init -q /src \
 && git -C /src fetch -q --depth 1 https://github.com/spring-projects/spring-petclinic.git "${PETCLINIC_REF}" \
 && git -C /src checkout -q FETCH_HEAD

# 2) Add the Prometheus registry and build
FROM maven:3.10.3-eclipse-temurin-21 AS build
COPY certs/ /certs/
RUN cat /certs/*.pem 2>/dev/null | awk '/BEGIN CERTIFICATE/{n++} n{print > ("/tmp/ca-" n ".pem")}'; \
    for c in /tmp/ca-*.pem; do [ -f "$c" ] || continue; \
      keytool -importcert -noprompt -cacerts -storepass changeit -alias "extra-$(basename $c .pem)" -file "$c" >/dev/null; \
    done
COPY --from=source /src /src
WORKDIR /src
RUN if ! grep -q micrometer-registry-prometheus pom.xml; then \
      awk '!done && /<\/dependencies>/ { \
             print "    <dependency>"; \
             print "      <groupId>io.micrometer</groupId>"; \
             print "      <artifactId>micrometer-registry-prometheus</artifactId>"; \
             print "      <scope>runtime</scope>"; \
             print "    </dependency>"; \
             done=1 } { print }' pom.xml > pom.tmp && mv pom.tmp pom.xml; \
    fi
RUN --mount=type=cache,target=/root/.m2 \
    mvn -B -q package -DskipTests -Dcheckstyle.skip=true -Dspring-javaformat.skip=true \
 && find target -maxdepth 1 -name '*.jar' ! -name '*.original' -exec cp {} /app.jar \;

# 3) Runtime
FROM eclipse-temurin:21.0.13.1_2-jre
COPY --from=build /app.jar /app.jar
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app.jar"]
