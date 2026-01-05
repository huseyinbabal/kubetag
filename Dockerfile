# Build stage
FROM golang:1.25-alpine AS builder

WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download

COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -o kubetag cmd/server/main.go

# Final stage
FROM alpine:latest

RUN apk --no-cache add \
    ca-certificates \
    aws-cli \
    && rm -rf /var/cache/apk/*

WORKDIR /app

# Copy binary and static files
COPY --from=builder /app/kubetag .
COPY --from=builder /app/web/static ./web/static

EXPOSE 8080

CMD ["./kubetag"]