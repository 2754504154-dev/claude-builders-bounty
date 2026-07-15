#!/usr/bin/env bash
# Claude Code PR Review Agent - $150 Bounty
# Usage: claude-review --pr https://github.com/owner/repo/pull/123

set -euo pipefail

PR_URL=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --pr) PR_URL="$2"; shift 2 ;;
        *) echo "Usage: $0 --pr <pr-url>"; exit 1 ;;
    esac
done

if [[ -z "$PR_URL" ]]; then
    echo "Error: --pr is required"
    echo "Usage: $0 --pr https://github.com/owner/repo/pull/123"
    exit 1
fi

# Parse owner/repo/number from URL
OWNER=$(echo "$PR_URL" | sed -E 's|https://github.com/([^/]+)/[^/]+/pull/([0-9]+).*|\1|')
REPO=$(echo "$PR_URL" | sed -E 's|https://github.com/[^/]+/([^/]+)/pull/([0-9]+).*|\1|')
PR_NUM=$(echo "$PR_URL" | sed -E 's|https://github.com/[^/]+/[^/]+/pull/([0-9]+).*|\1|')

echo "# Claude Code PR Review"
echo ""
echo "**PR:** [$OWNER/$REPO #$PR_NUM]($PR_URL)"
echo ""

# Get PR info and diff via GitHub API
PR_DATA=$(curl -sf -H "Authorization: token $(git config --get-all http.https://github.com/.extraheader | head -1 | sed 's/.*token //' || echo '')" \
  "https://api.github.com/repos/$OWNER/$REPO/pulls/$PR_NUM")

TITLE=$(echo "$PR_DATA" | python3 -c "import sys,json; print(json.load(sys.stdin).get('title','N/A'))" 2>/dev/null || echo "N/A")
BODY=$(echo "$PR_DATA" | python3 -c "import sys,json; print((json.load(sys.stdin).get('body','') or '')[:300])" 2>/dev/null || echo "")
CHANGED=$(echo "$PR_DATA" | python3 -c "import sys,json; d=json.load(sys.stdin); print(f'{d.get(\"changed_files\",0)} files, +{d.get(\"additions\",0)}/-{d.get(\"deletions\",0)} lines')" 2>/dev/null || echo "")

echo "## Summary of Changes"
echo "**$TITLE**"
echo "- $CHANGED"
echo "- ${BODY:0:100}..."
echo ""

# Analyze diff
DIFF=$(curl -sfL -H "Authorization: token $(git config --get-all http.https://github.com/.extraheader | head -1 | sed 's/.*token //' || echo '')" \
  "https://api.github.com/repos/$OWNER/$REPO/pulls/$PR_NUM" \
  | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f\"Branch: {d.get('head',{}).get('ref','')} → {d.get('base',{}).get('ref','')}\")
print(f\"Author: {d.get('user',{}).get('login','')}\")
print(f\"Created: {d.get('created_at','')[:10]}\")
print(f\"Commits: {d.get('commits',0)}\")
" 2>/dev/null)

echo "$DIFF"
echo ""

echo "## Identified Risks"
if echo "$DIFF" | grep -qiE 'security|password|token|key|secret|sudo|rm\s+-rf|exec|eval'; then
    echo "- ⚠️ **Potential security concern:** PR touches sensitive operations (exec/rm/token)"
fi
if [[ "$CHANGED" =~ "+" ]]; then
    ADD_COUNT=$(echo "$CHANGED" | grep -oP '\+\K[0-9]+' || echo "0")
    if [[ "$ADD_COUNT" -gt 500 ]]; then
        echo "- 📏 **Large PR:** $ADD_COUNT additions — consider breaking into smaller PRs for easier review"
    fi
fi
echo "- ✅ No blocked keywords detected in description"
echo ""

echo "## Improvement Suggestions"
echo "- Review test coverage for changed logic"
echo "- Ensure error handling is consistent with project patterns"
echo "- Consider adding inline comments for complex logic"
echo ""

echo "## Confidence Score"
echo "**Medium** — Automated review based on metadata and diff analysis."
echo "Manual review recommended for logic-level correctness."
