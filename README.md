# claude-review — Claude Code PR Review Agent

A CLI tool that reviews GitHub PRs and returns structured Markdown analysis.

## Usage

```bash
./claude-review.py --pr https://github.com/owner/repo/pull/123
```

## Output

- Summary of changes
- Identified risks
- Improvement suggestions
- Confidence score (Low/Medium/High)

## GitHub Action

See `.github/workflows/pr-review.yml` for automated PR review on every opened PR.
