#!/bin/bash

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$HOME/CKA-PREP-2026"
NS="echo-sound"

echo -e "${BLUE}=== Starting Question 12 Ingress Verification ===${NC}"
echo -e "${BLUE}Checking directory: ${SCRIPT_DIR}${NC}\n"

# 1. Check namespace 'echo-sound' and Deployment 'echo'
echo -n "Checking namespace '${NS}' and Deployment 'echo'... "
if ! kubectl get ns "$NS" &>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Namespace '${NS}' was not found. Re-run LabSetUp.bash to create it."
    return 1 2>/dev/null || exit 1
fi
READY_REPLICAS=$(kubectl -n "$NS" get deployment echo -o jsonpath='{.status.readyReplicas}' 2>/dev/null)
DESIRED_REPLICAS=$(kubectl -n "$NS" get deployment echo -o jsonpath='{.spec.replicas}' 2>/dev/null)
if [ -z "$DESIRED_REPLICAS" ] || [ "$READY_REPLICAS" != "$DESIRED_REPLICAS" ]; then
    echo -e "${RED}FAILED (ready: '${READY_REPLICAS:-0}/${DESIRED_REPLICAS:-0}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Ensure Deployment 'echo' in namespace '${NS}' is running and Ready."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK (${READY_REPLICAS}/${DESIRED_REPLICAS} ready)${NC}"

# 2. Check Service 'echo-service' (type NodePort, port 8080)
echo -n "Checking Service 'echo-service' (NodePort, port 8080)... "
SVC_TYPE=$(kubectl -n "$NS" get svc echo-service -o jsonpath='{.spec.type}' 2>/dev/null)
SVC_PORT=$(kubectl -n "$NS" get svc echo-service -o jsonpath='{.spec.ports[0].port}' 2>/dev/null)
NODE_PORT=$(kubectl -n "$NS" get svc echo-service -o jsonpath='{.spec.ports[0].nodePort}' 2>/dev/null)
if [ -z "$SVC_TYPE" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Service 'echo-service' not found in namespace '${NS}'. Expose deployment 'echo' with --type=NodePort --port=8080."
    return 1 2>/dev/null || exit 1
fi
if [ "$SVC_TYPE" != "NodePort" ] || [ "$SVC_PORT" != "8080" ] || [ -z "$NODE_PORT" ]; then
    echo -e "${RED}FAILED (type='${SVC_TYPE}', port='${SVC_PORT}', nodePort='${NODE_PORT:-none}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Service 'echo-service' must be type NodePort on port 8080."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK (NodePort ${NODE_PORT} -> port 8080)${NC}"

# 3. Check Ingress 'echo' exists in 'echo-sound' with nginx class
echo -n "Checking Ingress 'echo' exists with ingressClassName 'nginx'... "
ING_CLASS=$(kubectl -n "$NS" get ingress echo -o jsonpath='{.spec.ingressClassName}' 2>/dev/null)
ING_ANNOT=$(kubectl -n "$NS" get ingress echo -o jsonpath='{.metadata.annotations.kubernetes\.io/ingress\.class}' 2>/dev/null)
if ! kubectl -n "$NS" get ingress echo &>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Ingress 'echo' not found in namespace '${NS}'."
    return 1 2>/dev/null || exit 1
fi
if [ "$ING_CLASS" != "nginx" ] && [ "$ING_ANNOT" != "nginx" ]; then
    echo -e "${RED}FAILED (class='${ING_CLASS:-none}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Set spec.ingressClassName to 'nginx' on Ingress 'echo'."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 4. Check Ingress rule (example.org/echo -> echo-service:8080)
echo -n "Checking Ingress 'echo' rule (example.org/echo -> echo-service:8080)... "
ING_HOST=$(kubectl -n "$NS" get ingress echo -o jsonpath='{.spec.rules[0].host}' 2>/dev/null)
ING_PATH=$(kubectl -n "$NS" get ingress echo -o jsonpath='{.spec.rules[0].http.paths[0].path}' 2>/dev/null)
ING_PTYPE=$(kubectl -n "$NS" get ingress echo -o jsonpath='{.spec.rules[0].http.paths[0].pathType}' 2>/dev/null)
ING_SVC=$(kubectl -n "$NS" get ingress echo -o jsonpath='{.spec.rules[0].http.paths[0].backend.service.name}' 2>/dev/null)
ING_PORT=$(kubectl -n "$NS" get ingress echo -o jsonpath='{.spec.rules[0].http.paths[0].backend.service.port.number}' 2>/dev/null)

if [ "$ING_HOST" != "example.org" ] || [ "$ING_PATH" != "/echo" ]; then
    echo -e "${RED}FAILED (host='${ING_HOST}', path='${ING_PATH}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Set rule host to 'example.org' and path to '/echo'."
    return 1 2>/dev/null || exit 1
fi
if [ "$ING_SVC" != "echo-service" ] || [ "$ING_PORT" != "8080" ]; then
    echo -e "${RED}FAILED (backend='${ING_SVC}:${ING_PORT}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Set backend service to 'echo-service' on port '8080'."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK (${ING_PTYPE} ${ING_HOST}${ING_PATH} -> ${ING_SVC}:${ING_PORT})${NC}"

# 5. Check live HTTP 200 on NodePort and Ingress host
NODE_IP=$(kubectl get pod -n ingress-nginx -l app.kubernetes.io/component=controller -o jsonpath='{.items[0].status.hostIP}' 2>/dev/null)
if [ -z "$NODE_IP" ]; then
    NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}' 2>/dev/null)
fi

echo -n "Checking NodePort endpoint (http://${NODE_IP}:${NODE_PORT}/echo)... "
NP_CODE=$(curl -o /dev/null -s -w "%{http_code}" --max-time 5 "http://${NODE_IP}:${NODE_PORT}/echo")
if [ "$NP_CODE" != "200" ]; then
    echo -e "${RED}FAILED (HTTP ${NP_CODE})${NC}"
    echo -e "${YELLOW}Hint:${NC} Verify echo-service selector matches Deployment 'echo' pods and port 8080 is reachable."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK (HTTP 200)${NC}"

echo -n "Checking Ingress endpoint (http://example.org/echo)... "
ING_CODE=$(curl -o /dev/null -s -w "%{http_code}" --max-time 5 "http://example.org/echo")
if [ "$ING_CODE" != "200" ]; then
    echo -e "${RED}FAILED (HTTP ${ING_CODE})${NC}"
    echo -e "${YELLOW}Hint:${NC} Verify '/etc/hosts' maps '${NODE_IP} example.org' and ingress-nginx-controller is Running."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK (HTTP 200)${NC}"

echo -e "\n${GREEN}=================================================${NC}"
echo -e "${GREEN} SUCCESS: Question 12 Ingress verified!${NC}"
echo -e "${GREEN}=================================================${NC}\n"

# Record completion in local .progress file
CUR_Q_DIR="$(basename "$SCRIPT_DIR")"
if [ -f "$REPO_ROOT/scripts/next-question.sh" ]; then
    bash "$REPO_ROOT/scripts/next-question.sh" --record "$CUR_Q_DIR"
fi

# Interactive Transition Prompt (routes via .progress + next-question.sh)
read -p "Would you like to move to the next uncompleted question? (y/n): " choice

case "$choice" in
  [yY][eE][sS]|[yY])
    if [ -f "$REPO_ROOT/scripts/next-question.sh" ]; then
        NEXT_DIR=$(bash "$REPO_ROOT/scripts/next-question.sh" --resolve "$CUR_Q_DIR")
        bash "$REPO_ROOT/scripts/next-question.sh" "$CUR_Q_DIR"
        if [ -n "$NEXT_DIR" ] && [ -d "$REPO_ROOT/$NEXT_DIR" ]; then
            cd "$REPO_ROOT/$NEXT_DIR" || { return 1 2>/dev/null || exit 1; }
            if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
                exec bash
            fi
        fi
    else
        echo -e "${RED}Error: '$REPO_ROOT/scripts/next-question.sh' not found.${NC}"
        return 1 2>/dev/null || exit 1
    fi
    ;;
  *)
    echo -e "\n${BLUE}Exiting validation. Great work on ${CUR_Q_DIR}!${NC}"
    return 0 2>/dev/null || exit 0
    ;;
esac
