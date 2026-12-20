FROM dart:stable AS build
WORKDIR /app
COPY pubspec.* ./
RUN dart pub get
COPY . .
RUN dart compile exe bin/server.dart -o bin/server

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y poppler-utils ca-certificates libsqlite3-dev && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build /app/bin/server /app/server
COPY --from=build /app/public /app/public
RUN mkdir -p /app/uploads
EXPOSE 8000
CMD ["/app/server"]
