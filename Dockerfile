FROM python:3.12-slim-trixie AS build

RUN python -m venv /opt/venv
COPY requirements.txt .
RUN /opt/venv/bin/pip install --no-cache-dir -r requirements.txt

FROM python:3.12-slim-trixie

# The server runs as a fixed non-root uid. compose.yml builds with APP_UID/APP_GID
# set to the vault owner on the host, so notes we write keep the ownership the host
# (and any sync client) expects. The published image defaults to 10001.
ARG APP_UID=10001
ARG APP_GID=10001

WORKDIR /app

RUN { getent group "$APP_GID" >/dev/null || groupadd --gid "$APP_GID" mcpuser; } \
    && useradd --uid "$APP_UID" --gid "$APP_GID" --no-create-home --shell /usr/sbin/nologin mcpuser

COPY --from=build /opt/venv /opt/venv
ENV PATH=/opt/venv/bin:$PATH

# schema.py was missing here until now: it is imported unconditionally by
# server.py, so the image built green and the container died on ImportError. The
# CI docker job proves the image *builds*, not that it starts.
COPY entrypoint.sh vault.py schema.py documents.py changes.py api.py server.py ./
RUN chmod 0755 entrypoint.sh

# The change journal lives here, outside the vault -- inside it, Syncthing would
# replicate it and git would track a file that changes on every poll.
ENV STATE_DIR=/state
# /state (change journal) and /data (origo's OAuth store) are pre-created owned by
# the app user, so fresh named volumes inherit that ownership; no root chown at start.
RUN mkdir -p /state /data && chown "$APP_UID:$APP_GID" /state /data

USER ${APP_UID}:${APP_GID}

EXPOSE 8000
ENTRYPOINT ["./entrypoint.sh"]
