# Build from kindctl/go, with the l8bus checkout under test as the context "l8bus":
#   docker build -f node/Dockerfile --build-context l8bus=../../l8bus \
#     --build-context l8services=../../l8services .
FROM golang:1.27-alpine AS build
RUN apk add --no-cache git
# l8bus and l8services come from local checkouts, the other layer8 modules from GitHub
COPY --from=l8bus go/overlay /src/l8bus/go/overlay
WORKDIR /src/l8bus
RUN go mod init github.com/saichler/l8bus
COPY --from=l8services go/services /src/l8services/go/services
WORKDIR /src/l8services
RUN go mod init github.com/saichler/l8services
WORKDIR /src/kindctl
COPY agent agent
COPY node node
ENV CGO_ENABLED=0 GOPROXY=https://proxy.golang.org,direct GOPRIVATE=github.com/saichler
RUN --mount=type=cache,target=/go/pkg/mod go mod init github.com/saichler/kindctl/go \
 && go mod edit -replace github.com/saichler/l8bus=../l8bus \
 && go mod edit -replace github.com/saichler/l8services=../l8services \
 && (cd ../l8bus && go mod tidy) \
 && (cd ../l8services && go mod tidy) \
 && go mod tidy
RUN --mount=type=cache,target=/go/pkg/mod --mount=type=cache,target=/root/.cache/go-build \
    go build -o /out/node ./node

FROM alpine
COPY --from=build /out/node /usr/local/bin/node
ENTRYPOINT ["/usr/local/bin/node"]
