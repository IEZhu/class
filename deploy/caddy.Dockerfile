# syntax=docker/dockerfile:1
# Rebuild the same complete standard Caddy distribution with patched Go and
# dependencies (smallstep/certificates >= 0.31 drops go-jose/v3, which has no
# fix). Keep build/module metadata for package and vulnerability scans.
FROM docker.io/library/golang:1.27.5-alpine AS caddy-build
ADD --checksum=sha256:fdac2c0901e3e4064bf1da1558f9860cd175eecdf7179b17611d820008268e9b https://proxy.golang.org/github.com/caddyserver/caddy/v2/@v/v2.11.9.zip /tmp/caddy.zip
WORKDIR /build
# Building an entrypoint from a required module retains its real version.
# Building inside the extracted source records (devel), hiding root advisories.
RUN go mod init github.com/IEZhu/class/build/caddy \
    && go get github.com/caddyserver/caddy/v2/cmd/caddy@v2.11.9 \
    && go get github.com/go-chi/chi/v5@v5.5.0 golang.org/x/net@v0.65.0 golang.org/x/crypto@v0.62.0 \
        github.com/smallstep/certificates@v0.31.0 go.step.sm/crypto@v0.96.1 github.com/go-jose/go-jose/v4@v4.1.9 \
        github.com/klauspost/compress@v1.21.0 go.opentelemetry.io/otel/sdk@v1.48.0 go.opentelemetry.io/otel/sdk/log@v1.48.0 \
    && go get github.com/caddyserver/caddy/v2/cmd/caddy@v2.11.9 \
    && cmp /tmp/caddy.zip "$(go env GOMODCACHE)/cache/download/github.com/caddyserver/caddy/v2/@v/v2.11.9.zip" \
    && CGO_ENABLED=0 go build -mod=readonly -trimpath -buildvcs=false -o /out/caddy github.com/caddyserver/caddy/v2/cmd/caddy \
    && go version -m /out/caddy | grep -F 'github.com/caddyserver/caddy/v2' | grep -F 'v2.11.9' \
    && ! go version -m /out/caddy | grep -F '(devel)' \
    && ! go version -m /out/caddy | grep -F 'github.com/go-jose/go-jose/v3'

FROM docker.io/library/caddy:2-alpine
RUN apk upgrade --no-cache
COPY --from=caddy-build /out/caddy /usr/bin/caddy
