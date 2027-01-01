#!/usr/bin/env bash
# Build the l8test images and (re)deploy them to a kindctl cluster with 3 workers.
#   ./deploy.sh <cluster>
# L8BUS and L8SERVICES are the checkouts to test; default: the ones next to kindctl.
set -euo pipefail

[ $# -eq 1 ] || { echo "Usage: $0 <cluster>"; exit 1; }
CLUSTER="$1"
cd "$(dirname "${BASH_SOURCE[0]}")"
L8BUS="${L8BUS:-../../l8bus}"
[ -d "${L8BUS}/go/overlay" ] || { echo "No l8bus checkout at ${L8BUS}; set L8BUS."; exit 1; }
L8SERVICES="${L8SERVICES:-../../l8services}"
[ -d "${L8SERVICES}/go/services" ] || { echo "No l8services checkout at ${L8SERVICES}; set L8SERVICES."; exit 1; }

KUBECTL=(kubectl --context "kind-${CLUSTER}")
workers="$("${KUBECTL[@]}" get nodes -l '!node-role.kubernetes.io/control-plane' -o name | wc -l)"
[ "${workers}" -eq 3 ] || { echo "The tests need 3 worker nodes, ${CLUSTER} has ${workers}."; exit 1; }

for service in vnet node; do
  # The layer8 modules are fetched at their latest; NOCACHE=1 fetches them again
  docker build ${NOCACHE:+--no-cache} -f "${service}/Dockerfile" \
    --build-context "l8bus=${L8BUS}" --build-context "l8services=${L8SERVICES}" -t "kindctl/l8t-${service}:latest" .
  kind load docker-image --name "${CLUSTER}" "kindctl/l8t-${service}:latest"
done

# Start from fresh processes: tests leave services and counters behind
"${KUBECTL[@]}" delete namespace l8test --ignore-not-found
"${KUBECTL[@]}" apply -f ../k8s/l8test.yaml
for set in vnet node-1 node-2 node-3 observer; do
  "${KUBECTL[@]}" -n l8test rollout status "daemonset/${set}" --timeout=300s
done
"${KUBECTL[@]}" -n l8test get pods -o wide
