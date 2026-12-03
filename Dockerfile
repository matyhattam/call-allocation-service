# Build stage: compile a static binary with the full Go toolchain.
# The version matches the go directive in go.mod.
FROM golang:1.23.3 AS build

WORKDIR /src

# Copy the module files before the source, so the dependency layer stays
# cached when only code changes. (There are no dependencies yet; go.sum
# would be copied here too once there are.)
COPY go.mod ./
RUN go mod download

COPY cmd ./cmd
COPY internal ./internal

# CGO_ENABLED=0 gives a fully static binary that needs no libc, so it runs
# on the distroless static image. -trimpath and -s -w drop local paths and
# debug symbols to make the binary smaller and reproducible.
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/server ./cmd/server

# Final stage: no shell, no package manager, only the binary and CA certs.
FROM gcr.io/distroless/static-debian12:nonroot

COPY --from=build /out/server /server

USER nonroot:nonroot
EXPOSE 8080

# Exec form, so the binary is PID 1 and receives SIGTERM directly.
ENTRYPOINT ["/server"]
