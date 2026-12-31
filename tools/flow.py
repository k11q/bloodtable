#!/usr/bin/env python3
"""Checks that an issue says what its form asks for, and that a pull request belongs to such an issue.

tools/flow.py issue 12
tools/flow.py pr 34
"""
import json, re, subprocess, sys

# What each kind of issue has to say. The forms in .github/ISSUE_TEMPLATE ask for the same.
KINDS = {
    "bug": ["What happens", "What should happen", "Steps to reproduce", "Proof", "Where"],
    "enhancement": ["What is it for", "How it should work", "Acceptance criteria"],
    "task": ["What is to be done", "Why", "Acceptance criteria"],
}
PULL = ["What changes", "How it was checked"]
OPEN = re.compile(r"(?m)^\s*[-*] \[ \]")
BOX = re.compile(r"(?m)^\s*[-*] \[[ xX]\][ \t]+\S")


def sections(body):
    """The text below each heading, without comments. A form writes `_No response_` where nothing was."""
    body = re.sub(r"(?s)<!--.*?-->", "", body or "").replace("\r", "")
    parts = re.split(r"(?m)^#{2,4} +(.+?) *$", body)
    return {k: v.strip().replace("_No response_", "") for k, v in zip(parts[1::2], parts[2::2])}


def missing(said, wanted):
    return [f'"{name}" is empty or not there.' for name in wanted if not said.get(name)]


def issue_problems(issue, closes=False):
    if "pull_request" in issue:
        return ["This is a pull request, not an issue."]
    kinds = [x["name"] for x in issue["labels"] if x["name"] in KINDS]
    if len(kinds) != 1:
        return ["It needs exactly one of the labels " + ", ".join(KINDS) + "."]
    said = sections(issue["body"])
    out = missing(said, KINDS[kinds[0]])
    criteria = said.get("Acceptance criteria", "")
    if criteria and not BOX.search(criteria):
        out.append('"Acceptance criteria" needs lines that begin with "- [ ] ".')
    if closes and OPEN.search(criteria):
        out.append("Not all acceptance criteria are ticked. Tick what is done, or write \"Part of\" instead of \"Closes\".")
    return out


def linked(body):
    """The issues that a pull request names, and whether it closes them."""
    body = re.sub(r"(?s)<!--.*?-->", "", body or "")
    found = re.findall(r"(?i)\b(close[sd]?|fix(?:e[sd])?|resolve[sd]?|part of):? +#(\d+)", body)
    out = {}
    for word, number in found:
        out[int(number)] = out.get(int(number), False) or word.lower() != "part of"
    return out


def pull_problems(pull, get_issue):
    out = missing(sections(pull["body"]), PULL)
    issues = linked(pull["body"])
    if not issues:
        out.append('It names no issue. Write "Closes #12" or "Part of #12".')
    for number, closes in issues.items():
        issue = get_issue(number)
        if issue["state"] != "open":
            out.append(f"Issue #{number} is closed.")
        out += [f"Issue #{number}: {x}" for x in issue_problems(issue, closes)]
    return out


def get(path):
    return json.loads(subprocess.run(["gh", "api", "repos/{owner}/{repo}/" + path], capture_output=True, text=True, check=True).stdout)


def main():
    if len(sys.argv) != 3 or sys.argv[1] not in ("issue", "pr") or not sys.argv[2].isdigit():
        print(__doc__)
        return 2
    kind, number = sys.argv[1:]
    if kind == "issue":
        problems = issue_problems(get(f"issues/{number}"))
    else:
        problems = pull_problems(get(f"pulls/{number}"), lambda n: get(f"issues/{n}"))
    print("\n".join(problems) or "ok")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
