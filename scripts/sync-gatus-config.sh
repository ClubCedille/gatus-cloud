#!/bin/bash

URL="https://raw.githubusercontent.com/ClubCedille/gatus-cloud/main/scripts/config.yaml"
FILE="config.yaml"
LOCAL_PATH="/etc/gatus/config.yaml"
TMP_PATH="/tmp/config.yaml"
CONTAINER_NAME="gatus"

if ! curl -fsS -o "$TMP_PATH" "$URL"; then
    echo "Failed to fetch $FILE from the repository."
    exit 1
fi

# Never overwrite the local config with an error page or an empty response.
if [ ! -s "$TMP_PATH" ] || [ "$(head -n 1 "$TMP_PATH")" != "# Auto-generated Gatus configuration" ]; then
    echo "Fetched $FILE does not look like a Gatus configuration, refusing to update."
    exit 1
fi

# Self-heal: the container should be running, otherwise SIGHUP does nothing.
if ! docker ps -q --filter "name=^${CONTAINER_NAME}$" | grep -q .; then
    echo "$CONTAINER_NAME is not running, attempting to start it"
    docker start "$CONTAINER_NAME" >/dev/null 2>&1 || true
fi

if [ ! -f "$LOCAL_PATH" ] || ! cmp -s "$TMP_PATH" "$LOCAL_PATH"; then
    echo "Updating $LOCAL_PATH"
    cp "$TMP_PATH" "$LOCAL_PATH"
    chown 65534:65534 "$LOCAL_PATH"
    docker kill -s SIGHUP "$CONTAINER_NAME" >/dev/null 2>&1 || true
else
    echo "No changes detected in $FILE"
fi
