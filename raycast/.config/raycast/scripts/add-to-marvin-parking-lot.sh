#!/bin/bash

# @raycast.schemaVersion 1
# @raycast.title Add to Marvin Parking Lot
# @raycast.mode compact
# @raycast.description Add an Inbox task tagged Parking Lot
# @raycast.argument1 {"type":"text","placeholder":"Task"}

set -euo pipefail

keychain_service='Amazing Marvin Raycast API Token'
task="$1"

if [[ -z "${task//[[:space:]]/}" ]]; then
  echo 'Enter a task.'
  exit 1
fi

if ! token=$(/usr/bin/security find-generic-password -a "$USER" -s "$keychain_service" -w 2>/dev/null); then
  echo 'Add your Marvin API token to Keychain Access as "Amazing Marvin Raycast API Token".'
  exit 1
fi

if ! labels=$(/usr/bin/curl --fail --silent --show-error --connect-timeout 2 --max-time 5 \
  --header "X-API-Token: $token" \
  http://localhost:12082/api/labels); then
  echo "Could not reach Marvin's local API at http://localhost:12082."
  exit 1
fi

label_id=$(/usr/bin/osascript -l JavaScript - "$labels" <<'JXA'
function run(argv) {
  const label = JSON.parse(argv[0]).find((entry) => entry.title === 'Parking Lot');
  return label ? label._id : '';
}
JXA
)

if [[ -z "$label_id" ]]; then
  echo 'Marvin label "Parking Lot" was not found.'
  exit 1
fi

payload=$(/usr/bin/osascript -l JavaScript - "$task" "$label_id" <<'JXA'
function run(argv) {
  return JSON.stringify({ title: argv[0], labelIds: [argv[1]], done: false });
}
JXA
)

if ! /usr/bin/curl --fail --silent --show-error --connect-timeout 2 --max-time 5 \
  --request POST \
  --header "X-API-Token: $token" \
  --header 'Content-Type: application/json' \
  --data "$payload" \
  http://localhost:12082/api/addTask >/dev/null; then
  echo 'Marvin could not add the task.'
  exit 1
fi

echo "Added to Parking Lot: $task"
