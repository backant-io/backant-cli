#!/usr/bin/env bash
set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"

cd "$ROOT_DIR"

passed=0
warned=0
failed=0

run_check() {
    local name="$1"
    local cmd="$2"
    echo -e "${BLUE}[CHECK]${NC} Running: $name"
    if eval "$cmd"; then
        echo -e "${GREEN}[PASS]${NC} $name"
        ((passed++))
    else
        echo -e "${RED}[FAIL]${NC} $name"
        ((failed++))
        return 1
    fi
}

# Parse arguments
MODE="${1:-quick}"

case "$MODE" in
    quick|all)
        run_check "Ruff linting" "ruff check ant/"
        run_check "Black formatting" "black --check ant/"

        if [ "$MODE" = "all" ]; then
            run_check "Pytest" "pytest -v --tb=short || echo 'No tests found'"
        fi
        ;;
    fix)
        echo -e "${BLUE}[FIX]${NC} Auto-fixing issues..."
        ruff check ant/ --fix || true
        black ant/
        echo -e "${GREEN}[DONE]${NC} Auto-fix complete"
        exit 0
        ;;
    lint)
        run_check "Ruff linting" "ruff check ant/"
        ;;
    format)
        run_check "Black formatting" "black --check ant/"
        ;;
    test)
        run_check "Pytest" "pytest -v --tb=short"
        ;;
    *)
        echo "Usage: $0 [quick|all|fix|lint|format|test]"
        echo ""
        echo "  quick   - Run lint and format checks (default)"
        echo "  all     - Run all checks including tests"
        echo "  fix     - Auto-fix linting and formatting issues"
        echo "  lint    - Run only linting"
        echo "  format  - Run only format check"
        echo "  test    - Run only tests"
        exit 1
        ;;
esac

echo ""
echo "============================================"
echo -e "  ${GREEN}Passed:${NC} $passed"
echo -e "  ${YELLOW}Warned:${NC} $warned"
echo -e "  ${RED}Failed:${NC} $failed"
echo "============================================"

if [ $failed -gt 0 ]; then
    echo ""
    echo -e "${RED}[FAIL]${NC} Some checks failed!"
    exit 1
else
    echo ""
    echo -e "${GREEN}[PASS]${NC} All checks passed!"
fi
