# Container image for aircast + airupnp, built from this fork's source.
# Fork-only file (not in upstream philippe44/AirConnect).
FROM ubuntu:24.04 AS build
RUN apt-get update \
 && apt-get install -y --no-install-recommends build-essential libssl-dev ca-certificates \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /src
COPY . .
# Static binaries; prebuilt static libraries come from the git submodules.
RUN make -C aircast CC=gcc HOST=linux PLATFORM=x86_64 \
 && make -C airupnp CC=gcc HOST=linux PLATFORM=x86_64 \
 && ls -l bin/ \
 && install -m 0755 bin/aircast-linux-x86_64-static /out-aircast \
 && install -m 0755 bin/airupnp-linux-x86_64-static /out-airupnp

FROM debian:bookworm-slim
COPY --from=build /out-aircast /usr/local/bin/aircast
COPY --from=build /out-airupnp /usr/local/bin/airupnp
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod 0755 /usr/local/bin/docker-entrypoint.sh
LABEL org.opencontainers.image.source="https://github.com/tosih/AirConnect" \
      org.opencontainers.image.description="AirConnect (aircast + airupnp) built from the tosih fork"
# Runs as root: aircast needs a raw ICMP socket to check that devices are alive.
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
