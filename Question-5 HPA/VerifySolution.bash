#!/bin/bash

# Formatting colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Starting Question 5 HPA Verification ===${NC}"
echo -e "${BLUE}Checking directory: $(pwd)${NC}\n"

# Reusable Python validator for HPA spec
validate_hpa_spec() {
    python3 -c "
import sys, yaml

doc = yaml.safe_load(sys.stdin)
spec = (doc or {}).get('spec') or {}

target = spec.get('scaleTargetRef') or {}
if target.get('kind') != 'Deployment' or target.get('name') != 'apache-deployment':
    print('ERR:TARGET')
    sys.exit(2)

if spec.get('minReplicas') != 1 or spec.get('maxReplicas') != 4:
    print('ERR:REPLICAS')
    sys.exit(2)

cpu_ok = False
for m in (spec.get('metrics') or []):
    if m.get('type') == 'Resource':
        res = m.get('resource') or {}
        if res.get('name') == 'cpu':
            tgt = res.get('target') or {}
            if tgt.get('type') == 'Utilization' and tgt.get('averageUtilization') == 50:
                cpu_ok = True
                break

if not cpu_ok:
    print('ERR:CPU')
    sys.exit(2)

behavior = spec.get('behavior') or {}
scale_down = behavior.get('scaleDown') or {}
if scale_down.get('stabilizationWindowSeconds') != 30:
    print('ERR:WINDOW')
    sys.exit(2)

print('OK')
" 2>/dev/null
}

# 1. Check namespace 'autoscale'
echo -n "Checking namespace 'autoscale'... "
if ! kubectl get ns autoscale &>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Check your namespaces with 'kubectl get ns'. Does 'autoscale' exist?"
    exit 1
fi
echo -e "${GREEN}OK${NC}"

# 2. Check target deployment 'apache-deployment' exists in 'autoscale'
echo -n "Checking target deployment 'apache-deployment' in 'autoscale'... "
if ! kubectl get deployment apache-deployment -n autoscale &>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Run 'kubectl get deploy -n autoscale' to confirm 'apache-deployment' exists in the 'autoscale' namespace."
    exit 1
fi
echo -e "${GREEN}OK${NC}"

# 3. Check for any other HPA name in 'autoscale'
OTHER_HPAS=$(kubectl get hpa -n autoscale -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}' 2>/dev/null | grep -v '^$' | grep -v '^apache-server$')

if [ -n "$OTHER_HPAS" ]; then
    echo -e "Checking for unexpected HPA names in 'autoscale'... ${RED}FAILED${NC}"
    for WRONG_HPA in $OTHER_HPAS; do
        echo -e "${RED}Error:${NC} Found HPA named '${WRONG_HPA}' in namespace 'autoscale' instead of 'apache-server'."
        echo -e "${YELLOW}Explanation:${NC} Kubernetes resource names ('metadata.name') are immutable—you cannot simply edit or rename '${WRONG_HPA}' in place to 'apache-server'. You must delete it and recreate/apply an HPA with 'metadata.name: apache-server'."

        # Inspect whether the user's configuration on that HPA is otherwise valid
        WRONG_YAML=$(kubectl get hpa "$WRONG_HPA" -n autoscale -o yaml 2>/dev/null)
        WRONG_CHECK=$(echo "$WRONG_YAML" | validate_hpa_spec)
        if [ "$WRONG_CHECK" = "OK" ]; then
            echo -e "${GREEN}Config Check on '${WRONG_HPA}':${NC} Your underlying spec (target 'apache-deployment', min=1, max=4, 50% CPU, 30s scaleDown window) IS right—only the HPA name is wrong."
            echo -e "${YELLOW}Tip:${NC} Export it ('kubectl get hpa ${WRONG_HPA} -n autoscale -o yaml > ./hpa.yaml'), change 'metadata.name' to 'apache-server', delete '${WRONG_HPA}', and apply './hpa.yaml'."
        else
            echo -e "${YELLOW}Config Check on '${WRONG_HPA}':${NC} In addition to the wrong HPA name, the spec has an issue (${WRONG_CHECK})."
        fi
    done

    echo -e "\n${BLUE}--- Reference Notes (Partially right approach, but uses wrong HPA name) ---${NC}"
    cat << 'NOTES'
## This is partially right but produces the wrong HPA name ('apache-deployment' instead of 'apache-server')
# Possible Solution: Create HPA and patch scaling behavior
# Generic patch pattern:
# kubectl patch hpa <deploymentName> -n <nameSpace> --type=merge -p '<patch>'
#
# References:
# https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale-walkthrough/
# https://kubernetes.io/docs/concepts/workloads/autoscaling/horizontal-pod-autoscale/

kubectl autoscale deployment apache-deployment --cpu=50% --min=1 --max=4 -n autoscale

kubectl patch hpa apache-deployment -n autoscale --type=merge -p '
spec:
  behavior:
    scaleDown:
      stabilizationWindowSeconds: 30
      policies:
      - type: Percent
        value: 100
        periodSeconds: 15
    scaleUp:
      stabilizationWindowSeconds: 0
      policies:
      - type: Percent
        value: 100
        periodSeconds: 15
      - type: Pods
        value: 4
        periodSeconds: 15
      selectPolicy: Max
'
NOTES
    exit 1
fi

# 4. Check HPA named 'apache-server' exists in 'autoscale'
echo -n "Checking HPA 'apache-server' in 'autoscale'... "
HPA_YAML=$(kubectl get hpa apache-server -n autoscale -o yaml 2>/dev/null)
if [ -z "$HPA_YAML" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Run 'kubectl get hpa -n autoscale'. Make sure an HPA named 'apache-server' exists in the 'autoscale' namespace."
    exit 1
fi
echo -e "${GREEN}OK${NC}"

# 5. Validate target, min/max replicas, 50% CPU target, and 30s downscale stabilization window
echo -n "Validating HPA target, min/max replicas, CPU target (50%), and scaleDown stabilization window (30s)... "
CHECK_RESULT=$(echo "$HPA_YAML" | validate_hpa_spec)
PY_STATUS=$?

if [ "$PY_STATUS" -ne 0 ] || [ "$CHECK_RESULT" != "OK" ]; then
    echo -e "${RED}FAILED${NC}"
    case "$CHECK_RESULT" in
        ERR:TARGET)
            echo -e "${YELLOW}Hint:${NC} Inspect 'kubectl get hpa apache-server -n autoscale -o yaml' and check 'spec.scaleTargetRef'."
            ;;
        ERR:REPLICAS)
            echo -e "${YELLOW}Hint:${NC} Check 'spec.minReplicas' and 'spec.maxReplicas' on 'apache-server' in the 'autoscale' namespace."
            ;;
        ERR:CPU)
            echo -e "${YELLOW}Hint:${NC} Check 'spec.metrics' on 'apache-server' for CPU utilization target percentage."
            ;;
        ERR:WINDOW)
            echo -e "${YELLOW}Hint:${NC} Check 'spec.behavior.scaleDown.stabilizationWindowSeconds' on 'apache-server'."
            ;;
        *)
            echo -e "${YELLOW}Hint:${NC} Run 'kubectl describe hpa apache-server -n autoscale' and review the HPA specification."
            ;;
    esac
    exit 1
fi
echo -e "${GREEN}OK${NC}"

# 6. Bonus check: Check if HPA has observed metrics or recent scaling activity
echo -n "Checking live HPA status & metrics availability... "
CURRENT_METRICS=$(kubectl get hpa apache-server -n autoscale -o jsonpath='{.status.currentMetrics[0].resource.current.averageUtilization}' 2>/dev/null)
CURRENT_REPLICAS=$(kubectl get hpa apache-server -n autoscale -o jsonpath='{.status.currentReplicas}' 2>/dev/null)
if [ -n "$CURRENT_METRICS" ]; then
    echo -e "${GREEN}OK (Current CPU: ${CURRENT_METRICS}%, Replicas: ${CURRENT_REPLICAS:-unknown})${NC}"
else
    echo -e "${YELLOW}PARTIAL (HPA active; metrics-server may still be collecting samples)${NC}"
fi

echo -e "\n${GREEN}====================================================${NC}"
echo -e "${GREEN} SUCCESS: Question 5 HPA 'apache-server' verified!${NC}"
echo -e "${GREEN}====================================================${NC}\n"

# Bonus load test instructions
echo -e "${BLUE}Bonus Load Test (Observe HPA Scaling):${NC}"
echo "  1. Start a load generator pod targeting the apache service/deployment in 'autoscale':"
echo "     kubectl run load-generator --rm -it --image=busybox:1.36 -n autoscale -- /bin/sh -c 'while true; do wget -q -O- http://apache-deployment; done'"
echo "  2. Watch HPA and pods in another terminal:"
echo "     kubectl get hpa apache-server -n autoscale -w"
echo -e "     kubectl get pods -n autoscale -w\n"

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
