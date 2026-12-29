# PreToolUse hook: reads a tool call on stdin, prints a denial if needed. Side effects: reads the usage files.
import json
import sys
import time

from outils import config
from outils.guard_rules import find_denial
from outils.missions import load_account_uses


def main() -> None:
    raw, post = json.load(sys.stdin), config.get_post()
    tool_input = raw.get("tool_input") or {}
    workspace = (config.WORKSPACES_DIR / post).resolve()
    path = (workspace / str(tool_input.get("file_path") or tool_input.get("notebook_path") or "")).resolve()
    is_mine = path.is_relative_to(workspace)
    percents = {use.account: use.highest_percent for use in load_account_uses(time.time())}
    reason = find_denial(
        tool_name=raw["tool_name"], tool_input=tool_input, post=post, used_percent=percents.get(config.get_account(), 100.0),
        base_path=str(path.relative_to(workspace)) if is_mine else None, is_foreign=not is_mine and path.is_relative_to(config.WORKSPACES_DIR))
    if reason:
        print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "deny", "permissionDecisionReason": reason}}, ensure_ascii=False))


if __name__ == "__main__":
    main()
