# vanilla-go - stdlib-only Go web app. Builds fully offline (no deps to fetch).
FROM golang:1.27-alpine AS build
WORKDIR /app
# Disable network module fetches - this template has no external dependencies. A committed vendor/
# directory is used automatically (no -mod=mod here: that flag would ignore it and fail offline).
ENV GOPROXY=off
COPY . .
RUN CGO_ENABLED=0 go build -trimpath -o /app/server .

FROM alpine:3.24
WORKDIR /app
COPY --from=build /app/server /app/server
EXPOSE 80
CMD ["/app/server"]
