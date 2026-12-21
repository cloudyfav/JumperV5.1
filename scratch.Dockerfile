FROM oven/bun:1.3.8 AS bun
FROM rust:1-bookworm AS build
COPY --from=bun /usr/local/bin/bun /usr/local/bin/bun

# Install dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    clang-16 llvm-16 lld-16 libclang-16-dev cmake ninja-build nasm \
    python3 perl git curl ca-certificates pkg-config libssl-dev \
    && rm -rf /var/lib/apt/lists/*

ENV PATH="/usr/lib/llvm-16/bin:$PATH"

# Install Windows cross-compilation tools
RUN rustup target add x86_64-pc-windows-msvc \
    && cargo install --locked cargo-xwin --version 0.25.0
RUN rustup component add rustfmt && rustfmt --version

# Copy the Scratch interface
WORKDIR /src
COPY scratch-interface/ ./

# Build Linux
RUN cargo build --locked --release --target x86_64-unknown-linux-gnu \
    && install -Dm755 target/x86_64-unknown-linux-gnu/release/rlbot-scratch-bridge \
    /out/x86_64-unknown-linux-gnu/Jumper

# Build Windows
RUN AWS_LC_SYS_CMAKE_BUILDER=1 CMAKE_GENERATOR=Ninja \
    cargo xwin build --locked --release --target x86_64-pc-windows-msvc \
    && install -Dm755 target/x86_64-pc-windows-msvc/release/rlbot-scratch-bridge.exe \
    /out/x86_64-pc-windows-msvc/Jumper.exe

# Prepare Bob's output
FROM debian:bookworm-slim
WORKDIR /out

COPY --from=build /out/ ./

COPY project.sb3 x86_64-unknown-linux-gnu/project.sb3
COPY project.sb3 x86_64-pc-windows-msvc/project.sb3

# Package for Bob
CMD ["tar", "-cf", "-", "x86_64-unknown-linux-gnu", "x86_64-pc-windows-msvc"]