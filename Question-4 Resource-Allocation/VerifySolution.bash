#!/bin/bash

# Formatting colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Starting Question 4 WordPress Deployment Verification ===${NC}"
echo -e "${BLUE}Checking directory: $(pwd)${NC}\n"

# 1. Check that the wordpress deployment exists in the cluster
echo -n "Checking deployment 'wordpress'... "
DEPLOY_YAML=$(kubectl get deployment wordpress -o yaml 2>/dev/null)
if [ -z "$DEPLOY_YAML" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Check your deployments with 'kubectl get deployments' (and check namespaces if needed). Is the 'wordpress' deployment present?"
    exit 1
fi
echo -e "${GREEN}OK${NC}"

# 2. Check replicas count is 3
echo -n "Checking replica count (expected: 3)... "
DESIRED_REPLICAS=$(echo "$DEPLOY_YAML" | python3 -c "
import sys, yaml
doc = yaml.safe_load(sys.stdin)
spec = (doc or {}).get('spec') or {}
print(spec.get('replicas', ''))
" 2>/dev/null)

if [ "$DESIRED_REPLICAS" != "3" ]; then
    echo -e "${RED}FAILED (found: ${DESIRED_REPLICAS:-unset})${NC}"
    echo -e "${YELLOW}Hint:${NC} Inspect the replica count in 'kubectl get deployment wordpress -o yaml' or 'kubectl get deployments'. Check how many replicas are configured."
    exit 1
fi
echo -e "${GREEN}OK (3)${NC}"

# 3. Validate container resource requests (minimum) and limits (maximum)
echo -n "Validating resource requests and limits on 'wordpress'... "
CHECK_OUTPUT=$(echo "$DEPLOY_YAML" | python3 -c "
import sys, yaml

def parse_cpu(val):
    if val is None:
        return None
    s = str(val).strip()
    if s.endswith('m'):
        return float(s[:-1])
    return float(s) * 1000.0

def parse_mem(val):
    if val is None:
        return None
    s = str(val).strip()
    units = {
        'Ki': 1024,
        'Mi': 1024**2,
        'Gi': 1024**3,
        'K': 1000,
        'M': 1000**2,
        'G': 1000**3,
    }
    for suffix, mult in units.items():
        if s.endswith(suffix):
            return float(s[:-len(suffix)]) * mult
    return float(s)

doc = yaml.safe_load(sys.stdin)
containers = (((doc or {}).get('spec') or {}).get('template') or {}).get('spec', {}).get('containers') or []

if not containers:
    print('ERR:NO_CONTAINERS')
    sys.exit(2)

for c in containers:
    res = c.get('resources') or {}
    reqs = res.get('requests') or {}
    lims = res.get('limits') or {}

    if not reqs or not lims:
        print('ERR:MISSING_BLOCK')
        sys.exit(2)

    r_cpu, l_cpu = parse_cpu(reqs.get('cpu')), parse_cpu(lims.get('cpu'))
    r_mem, l_mem = parse_mem(reqs.get('memory')), parse_mem(lims.get('memory'))

    if r_cpu is None or l_cpu is None:
        print('ERR:MISSING_CPU')
        sys.exit(2)
    if r_mem is None or l_mem is None:
        print('ERR:MISSING_MEM')
        sys.exit(2)
    if r_cpu > l_cpu:
        print('ERR:CPU_REQ_GT_LIM')
        sys.exit(2)
    if r_mem > l_mem:
        print('ERR:MEM_REQ_GT_LIM')
        sys.exit(2)
    if int(r_cpu) != 300 or int(l_cpu) != 400:
        print('ERR:CPU_MISMATCH')
        sys.exit(2)
    if int(r_mem) != 600 * 1024**2 or int(l_mem) != 700 * 1024**2:
        print('ERR:MEM_MISMATCH')
        sys.exit(2)

print('OK')
" 2>/dev/null)
PY_STATUS=$?

if [ "$PY_STATUS" -ne 0 ] || [ "$CHECK_OUTPUT" != "OK" ]; then
    echo -e "${RED}FAILED${NC}"
    case "$CHECK_OUTPUT" in
        ERR:MISSING_BLOCK)
            echo -e "${YELLOW}Hint:${NC} Check 'kubectl get deployment wordpress -o yaml' under the container spec—both 'requests' and 'limits' should be present under 'resources'."
            ;;
        ERR:MISSING_CPU)
            echo -e "${YELLOW}Hint:${NC} Look at 'resources' in 'kubectl get deployment wordpress -o yaml'—both 'requests' and 'limits' need a 'cpu' entry."
            ;;
        ERR:MISSING_MEM)
            echo -e "${YELLOW}Hint:${NC} Look at 'resources' in 'kubectl get deployment wordpress -o yaml'—both 'requests' and 'limits' need a 'memory' entry."
            ;;
        ERR:CPU_REQ_GT_LIM)
            echo -e "${YELLOW}Hint:${NC} Check your CPU values in 'kubectl get deployment wordpress -o yaml'—minimum requests should not exceed maximum limits."
            ;;
        ERR:MEM_REQ_GT_LIM)
            echo -e "${YELLOW}Hint:${NC} Check your memory values in 'kubectl get deployment wordpress -o yaml'—minimum requests should not exceed maximum limits."
            ;;
        ERR:CPU_MISMATCH)
            echo -e "${YELLOW}Hint:${NC} Check the CPU values under 'resources' in 'kubectl get deployment wordpress -o yaml' against the task requirements."
            ;;
        ERR:MEM_MISMATCH)
            echo -e "${YELLOW}Hint:${NC} Check the memory values under 'resources' in 'kubectl get deployment wordpress -o yaml' against the task requirements."
            ;;
        *)
            echo -e "${YELLOW}Hint:${NC} Inspect 'kubectl get deployment wordpress -o yaml' around the container's 'resources' section."
            ;;
    esac
    exit 1
fi
echo -e "${GREEN}OK${NC}"

# 4. Check that pods are running and ready
echo -n "Checking WordPress pods status... "
READY_PODS=$(kubectl get pods -l app=wordpress -o jsonpath='{range .items[*]}{.status.phase}{":"}{range .status.containerStatuses[*]}{.ready}{end}{"\n"}{end}' 2>/dev/null | grep -c "^Running:true$")

if [ "$READY_PODS" -lt 3 ]; then
    echo -e "${RED}FAILED (${READY_PODS:-0}/3 Ready)${NC}"
    echo -e "${YELLOW}Hint:${NC} Run 'kubectl rollout status deployment wordpress' and 'kubectl get pods -l app=wordpress' to see why pods are not all Running and Ready yet."
    exit 1
fi
echo -e "${GREEN}OK (3/3 Ready)${NC}"

echo -e "\n${GREEN}====================================================${NC}"
echo -e "${GREEN} SUCCESS: WordPress deployment (3 replicas & resources) verified!${NC}"
echo -e "${GREEN}====================================================${NC}\n"

# Helpful workflow notes
echo -e "${BLUE}Helpful Workflow Notes:${NC}"
echo "  kubectl scale deploy wordpress --replicas=0          # stop the deployment"
echo "  kubectl edit deployment wordpress                  # edit deployment (can set replicas: 3 here to save a step and time)"
echo "  kubectl scale deployment wordpress --replicas=3      # or scale replicas directly to 3"
echo "  kubectl rollout restart deployment wordpress       # start / roll out the deployment"
echo "  kubectl rollout status deployment wordpress        # check rollout status"
echo -e "  kubectl get pods -l app=wordpress                  # show the pods\n"

# Record completion in local .progress file
REPO_ROOT="$HOME/CKA-PREP-2026"
CUR_Q_DIR="$(basename "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)")"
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
    echo -e "
${BLUE}Exiting validation. Great work on ${CUR_Q_DIR}!${NC}"
    return 0 2>/dev/null || exit 0
    ;;
esac
