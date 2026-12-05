ARG VERSION=dev

FROM --platform=$BUILDPLATFORM golang:1.27 AS build

ENV CGO_ENABLED=0

WORKDIR /go/src/app

COPY go.mod go.sum ./

RUN --mount=type=cache,target=/go/pkg/mod \
    go mod download

COPY . .

ARG VERSION
ARG TARGETOS
ARG TARGETARCH

RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    set -eu; \
    export GOOS="${TARGETOS}" GOARCH="${TARGETARCH}"; \
    go vet -v ./...; \
    go build -ldflags="-w -s -X crusoe-registry-token-issuer/internal.Version=${VERSION}" \
        -trimpath \
        -o /go/bin/crusoe-registry-token-issuer;

FROM gcr.io/distroless/static-debian13:nonroot@sha256:8ce6dd87e9823c5b48dcfb2c8604714ccb351ce59607327bcc4957448da279b5

ARG VERSION

LABEL \
    org.opencontainers.image.title="crusoe-registry-token-issuer" \
    org.opencontainers.image.description="Crusoe Container Registry (CCR) token broker for secret managers" \
    org.opencontainers.image.source="https://github.com/JetBrains-Research/crusoe-registry-token-issuer" \
    org.opencontainers.image.authors="ozren.dabic@jetbrains.com" \
    org.opencontainers.image.licenses="MIT" \
    org.opencontainers.image.version=$VERSION

USER 65532:65532

COPY --from=build --chmod=755 /go/bin/crusoe-registry-token-issuer /usr/local/bin/

CMD ["crusoe-registry-token-issuer"]
