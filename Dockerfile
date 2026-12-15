# Multi-stage build to avoid having build/install artifacts in the final runtime Docker image.

# ---- Frontend build ----
FROM node:26 AS frontend-build

WORKDIR /app
COPY frontend/ .
RUN npm ci && npm run build

# ---- Build ----
FROM golang:1.27 AS build

WORKDIR /app

COPY go.mod go.sum ./
RUN go mod download

COPY main.go .
COPY --from=frontend-build /app/dist /app/frontend/dist

# Static binary (no libc needed), without debug symbols
RUN CGO_ENABLED=0 go build -ldflags="-s -w" -o react-app

# ---- Runtime ----
# Empty image with only the binary in it, runs as a non-root user
FROM scratch AS runtime

USER 65532:65532

WORKDIR /app

COPY --from=build /app/react-app /react-app

# expose default port by default
EXPOSE 8080

CMD ["/react-app"]
