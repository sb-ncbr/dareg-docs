# Prebuilt documentation image (Helm chart `mode: image`).
#
# Overlays this repository onto the CERIT-SC Fumadocs framework image and builds the site at
# image-build time, so the pod only runs `pnpm start`. Build it with `make image`.

ARG FUMA_IMAGE=cerit.io/docs/fuma:v16.17.1
FROM ${FUMA_IMAGE}

# Next.js evaluates redirects and page metadata at build time, so both are baked into the image.
ARG STARTPAGE=/en/docs/overview
ARG HOST=ingest-docs.dyn.cloud.e-infra.cz
# Optional path prefix, e.g. /docs (must match the chart's basePath).
ARG BASE_PATH=
ENV STARTPAGE=${STARTPAGE} \
    HOST=${HOST} \
    BASE_PATH=${BASE_PATH} \
    NEXT_TELEMETRY_DISABLED=1 \
    AUTH_TRUST_HOST=true

WORKDIR /opt/fumadocs
# Same overlay the framework's start script does in `mode: git` (see .dockerignore).
COPY --chown=1000:1000 . /opt/fumadocs/
RUN pnpm build

EXPOSE 3000
CMD ["pnpm", "start"]
