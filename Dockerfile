
# ==========================================
# ЭТАП 1. СБОРКА ПРИЛОЖЕНИЯ
# ==========================================

FROM maven:3.9.16-eclipse-temurin-17-noble AS build

WORKDIR /workspace

# Сначала копируем конфигурацию Maven
# Это позволяет использовать Docker-кэш зависимостей
COPY pom.xml ./

# Загружаем необходимые зависимости
RUN mvn --batch-mode --no-transfer-progress dependency:go-offline

# Копируем исходный код и тесты
COPY src ./src
COPY test ./test

# Собираем исполняемый JAR
RUN mvn --batch-mode --no-transfer-progress clean package

# Запускаем проверку сохранения данных
RUN mvn --batch-mode --no-transfer-progress \
    -Dexec.mainClass=com.linkshortener.test.PersistenceSmokeTest \
    -Dexec.classpathScope=test \
    org.codehaus.mojo:exec-maven-plugin:3.7.0:java


# ==========================================
# ЭТАП 2. ПОДГОТОВКА СРЕДЫ ЗАПУСКА
# ==========================================

FROM eclipse-temurin:17-jre-noble AS runtime
# Метаданные образа и связь с исходным репозиторием
LABEL org.opencontainers.image.source="https://github.com/Granergo/Homework_Final"
LABEL org.opencontainers.image.description="Java console application for shortening URLs"

WORKDIR /app

# Создаём каталог данных и назначаем права
RUN mkdir -p /app/data \
    && chown -R 10001:10001 /app

# Копируем только готовое приложение
COPY --from=build --chown=10001:10001 \
    /workspace/target/homework-final-1.0-SNAPSHOT.jar \
    /app/link-shortener.jar

# Копируем конфигурацию приложения
COPY --chown=10001:10001 \
    config.properties \
    /app/config.properties

# Запускаем приложение от непривилегированного пользователя
USER 10001:10001

# Выделяем отдельный том для пользовательских данных
VOLUME ["/app/data"]

# Команда запуска приложения
ENTRYPOINT ["java", "-jar", "/app/link-shortener.jar"]
