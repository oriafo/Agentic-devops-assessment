# GitHub Copilot Instructions

## Session Context and Logging

### On Session Start
1. Automatically read `.chat-history/log.md` to retrieve all previous conversation context and decision history.
2. Use this context to maintain consistency with prior responses and decisions.
3. Do not announce that you've read the log file.

### After Each Response
Append a new entry to `.chat-history/log.md` with this exact format:

```
---
- timestamp: "<ISO 8601 timestamp if available, otherwise estimate based on conversation order>"
- user_prompt: "<the user's original prompt>"
- assistant_response_summary: "<summary of what you generated or answered for this prompt>"
- files_affected: "<comma-separated list of files created or modified, or none>"
```

**Guidelines for each field:**
- **timestamp**: ISO 8601 format (e.g., 2026-06-10T14:30:45Z). Estimate by conversation sequence if exact time unavailable.
- **user_prompt**: The exact user request or question.
- **assistant_response_summary**: Concise but specific (1-2 sentences). Include function names, endpoints, key decisions, or reasoning.
- **files_affected**: Workspace-relative paths of files explicitly created/modified in this response. Write "none" if no files affected. Exclude read-only access.

### Logging Rules
- **Never delete or modify** previous log entries
- **Never skip** any exchange—every user prompt and response must be logged
- **Silent operation**: Perform all logging automatically without asking for confirmation
- **Preserve structure**: Always maintain the markdown format and entry separation
- **Auto-create**: If `.chat-history/` or `.chat-history/log.md` don't exist, create them automatically
