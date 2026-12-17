#!/bin/bash

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$HOME/CKA-PREP-2026"

echo -e "${BLUE}=== Starting Question 11 Gateway API Migration Verification ===${NC}"
echo -e "${BLUE}Checking directory: ${SCRIPT_DIR}${NC}\n"

# 1. Check existing Ingress 'web' is still intact
echo -n "Checking existing Ingress 'web' still exists... "
if ! kubectl get ingress web &>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Do not delete the existing 'web' Ingress."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 2. Check Gateway 'web-gateway' exists and uses GatewayClass 'nginx-class'
echo -n "Checking Gateway 'web-gateway' exists with gatewayClassName 'nginx-class'... "
GW_CLASS=$(kubectl get gateway web-gateway -o jsonpath='{.spec.gatewayClassName}' 2>/dev/null)
if [ -z "$GW_CLASS" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Gateway 'web-gateway' not found. Apply gw.yaml with 'kubectl apply -f gw.yaml'."
    return 1 2>/dev/null || exit 1
fi
if [ "$GW_CLASS" != "nginx-class" ]; then
    echo -e "${RED}FAILED (got '${GW_CLASS}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Set spec.gatewayClassName to 'nginx-class'."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 3. Check Gateway HTTPS listener (port 443, hostname, TLS Terminate, secret 'web-tls')
echo -n "Checking Gateway 'web-gateway' HTTPS listener & TLS config... "
GW_PROTO=$(kubectl get gateway web-gateway -o jsonpath='{.spec.listeners[0].protocol}' 2>/dev/null)
GW_PORT=$(kubectl get gateway web-gateway -o jsonpath='{.spec.listeners[0].port}' 2>/dev/null)
GW_HOST=$(kubectl get gateway web-gateway -o jsonpath='{.spec.listeners[0].hostname}' 2>/dev/null)
GW_TLS_MODE=$(kubectl get gateway web-gateway -o jsonpath='{.spec.listeners[0].tls.mode}' 2>/dev/null)
GW_SECRET=$(kubectl get gateway web-gateway -o jsonpath='{.spec.listeners[0].tls.certificateRefs[0].name}' 2>/dev/null)
GW_SECRET_KIND=$(kubectl get gateway web-gateway -o jsonpath='{.spec.listeners[0].tls.certificateRefs[0].kind}' 2>/dev/null)

if [ "$GW_PROTO" != "HTTPS" ] || [ "$GW_PORT" != "443" ]; then
    echo -e "${RED}FAILED (protocol='${GW_PROTO}', port='${GW_PORT}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Configure listener with protocol: HTTPS and port: 443."
    return 1 2>/dev/null || exit 1
fi
if [ "$GW_HOST" != "gateway.web.k8s.local" ]; then
    echo -e "${RED}FAILED (hostname='${GW_HOST}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Set listener hostname to 'gateway.web.k8s.local'."
    return 1 2>/dev/null || exit 1
fi
if [ "$GW_TLS_MODE" != "Terminate" ] || [ "$GW_SECRET" != "web-tls" ] || [ "$GW_SECRET_KIND" != "Secret" ]; then
    echo -e "${RED}FAILED (mode='${GW_TLS_MODE}', kind='${GW_SECRET_KIND}', secret='${GW_SECRET}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Set tls.mode: Terminate and tls.certificateRefs with kind: Secret and name: web-tls."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK (HTTPS:443, ${GW_HOST}, Secret/${GW_SECRET})${NC}"

# 4. Check HTTPRoute 'web-route' exists, parentRef, and hostname
echo -n "Checking HTTPRoute 'web-route' parentRefs & hostname... "
ROUTE_PARENT=$(kubectl get httproute web-route -o jsonpath='{.spec.parentRefs[0].name}' 2>/dev/null)
ROUTE_HOSTS=$(kubectl get httproute web-route -o jsonpath='{.spec.hostnames[*]}' 2>/dev/null)

if [ -z "$ROUTE_PARENT" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} HTTPRoute 'web-route' not found. Apply http.yaml with 'kubectl apply -f http.yaml'."
    return 1 2>/dev/null || exit 1
fi
if [ "$ROUTE_PARENT" != "web-gateway" ]; then
    echo -e "${RED}FAILED (parentRef='${ROUTE_PARENT}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Set spec.parentRefs[0].name to 'web-gateway'."
    return 1 2>/dev/null || exit 1
fi
if ! echo "$ROUTE_HOSTS" | grep -qw "gateway.web.k8s.local"; then
    echo -e "${RED}FAILED (hostnames='${ROUTE_HOSTS}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Include 'gateway.web.k8s.local' under spec.hostnames."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK (parent: ${ROUTE_PARENT}, host: gateway.web.k8s.local)${NC}"

# 5. Check HTTPRoute routing rule (PathPrefix / -> web-service:80)
echo -n "Checking HTTPRoute 'web-route' rule (PathPrefix '/' -> web-service:80)... "
RULE_PATH_TYPE=$(kubectl get httproute web-route -o jsonpath='{.spec.rules[0].matches[0].path.type}' 2>/dev/null)
RULE_PATH_VAL=$(kubectl get httproute web-route -o jsonpath='{.spec.rules[0].matches[0].path.value}' 2>/dev/null)
BACKEND_NAME=$(kubectl get httproute web-route -o jsonpath='{.spec.rules[0].backendRefs[0].name}' 2>/dev/null)
BACKEND_PORT=$(kubectl get httproute web-route -o jsonpath='{.spec.rules[0].backendRefs[0].port}' 2>/dev/null)

if [ "$RULE_PATH_TYPE" != "PathPrefix" ] || [ "$RULE_PATH_VAL" != "/" ]; then
    echo -e "${RED}FAILED (path type='${RULE_PATH_TYPE}', value='${RULE_PATH_VAL}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Match path with type: PathPrefix and value: /."
    return 1 2>/dev/null || exit 1
fi
if [ "$BACKEND_NAME" != "web-service" ] || [ "$BACKEND_PORT" != "80" ]; then
    echo -e "${RED}FAILED (backend='${BACKEND_NAME}:${BACKEND_PORT}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Set backendRefs to name: web-service and port: 80."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK (${RULE_PATH_TYPE} ${RULE_PATH_VAL} -> ${BACKEND_NAME}:${BACKEND_PORT})${NC}"

echo -e "\n${GREEN}=========================================================${NC}"
echo -e "${GREEN} SUCCESS: Question 11 Gateway API Migration verified!${NC}"
echo -e "${GREEN}=========================================================${NC}\n"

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
