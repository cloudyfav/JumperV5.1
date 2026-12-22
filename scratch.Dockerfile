FROM rust:1.91.1-bookworm AS build

RUN apt-get update && apt-get install -y --no-install-recommends gcc-mingw-w64-x86-64 \
    && rm -rf /var/lib/apt/lists/* \
    && rustup target add x86_64-pc-windows-gnu x86_64-unknown-linux-musl

RUN cargo install --locked --git https://github.com/cloudyfav/rlbot-scratch-compiler.git \
    --rev cc28cec9fe691e56b5b4bd25bd5ba5177f460f10 rlbot-scratch-compiler

WORKDIR /bot
COPY project.sb3 bot.toml loadout.toml logo.png ./
RUN rlbot-scratch-compiler --sb3 project.sb3 --packetrate { packetrate } --bob --out /build

WORKDIR /build
RUN cargo build --locked --release --target x86_64-pc-windows-gnu --target x86_64-unknown-linux-musl

FROM debian:bookworm-slim
WORKDIR /out
COPY --from=build /build/target/x86_64-pc-windows-gnu/release/scratch-bot.exe x86_64-pc-windows-gnu/
COPY --from=build /build/target/x86_64-unknown-linux-musl/release/scratch-bot x86_64-unknown-linux-musl/
CMD ["tar", "-cf", "-", "x86_64-pc-windows-gnu", "x86_64-unknown-linux-musl"]
