# syntax=docker/dockerfile:1

FROM golang:1.22-alpine AS build
WORKDIR /src
COPY go.mod ./
COPY *.go ./
COPY web/ web/
RUN CGO_ENABLED=0 go test ./...
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/reloc-revived .

FROM alpine:3.21
RUN apk add --no-cache ca-certificates tzdata \
 && adduser -D -H -u 10001 reloc \
 && mkdir -p /data \
 && chown reloc:reloc /data
COPY --from=build /out/reloc-revived /usr/local/bin/reloc-revived
USER reloc
WORKDIR /data
EXPOSE 8463 8464
VOLUME ["/data"]
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -q -O /dev/null http://127.0.0.1:8464/healthz || exit 1
ENTRYPOINT ["reloc-revived"]
CMD ["-state", "/data/reloc-state.json"]
