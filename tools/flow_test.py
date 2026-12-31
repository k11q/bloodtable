#!/usr/bin/env python3
"""Tests of flow.py, and that the forms ask for what it checks."""
import os, re
import flow

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))


def issue(body, *labels, **more):
    return {"body": body, "labels": [{"name": x} for x in labels], "state": "open", **more}


def task(criteria):
    return issue(f"### What is to be done\n\nA\n\n### Why\n\nB\n\n### Acceptance criteria\n\n{criteria}\n", "task")


def pull(first, rest="### What changes\n\nA\n\n### How it was checked\n\nB"):
    return {"body": f"{first}\n\n{rest}"}


for file, kind in [("bug", "bug"), ("feature", "enhancement"), ("task", "task")]:
    text = open(f".github/ISSUE_TEMPLATE/{file}.yml", encoding="utf-8").read()
    assert f"labels: [{kind}]" in text
    assert re.findall(r"(?m)^      label: (.+)$", text) == flow.KINDS[kind] and text.count("required: true") == len(flow.KINDS[kind])
template = open(".github/PULL_REQUEST_TEMPLATE.md", encoding="utf-8").read()
assert all(f"### {x}\n" in template for x in flow.PULL)

assert flow.issue_problems(task("- [ ] One")) == []
assert flow.issue_problems(task("- [x] One\r\n- [X] Two"), closes=True) == []
assert "Not all" in flow.issue_problems(task("- [x] One\n- [ ] Two"), closes=True)[0]
assert len(flow.issue_problems(task("It works"))) == 1 and len(flow.issue_problems(task("- [ ] "))) == 1
assert flow.issue_problems(task("_No response_")) == ['"Acceptance criteria" is empty or not there.']
assert "labels" in flow.issue_problems(issue("", "question"))[0] and "labels" in flow.issue_problems(issue("", "bug", "task"))[0]
assert len(flow.issue_problems(issue(None, "bug"))) == 5
assert "pull request" in flow.issue_problems(issue("", pull_request={}))[0]

assert flow.linked("Closes #1, fixes #2\nPart of #3\n<!-- Closes #4 -->\nsee #5") == {1: True, 2: True, 3: False}
issues = {1: task("- [x] One"), 2: task("- [ ] One"), 3: {**task("- [x] One"), "state": "closed"}}
assert flow.pull_problems(pull("Closes #1"), issues.get) == []
assert flow.pull_problems(pull("Part of #2"), issues.get) == []
assert "Not all" in flow.pull_problems(pull("Closes #2"), issues.get)[0]
assert flow.pull_problems(pull("Closes #3"), issues.get) == ["Issue #3 is closed."]
# The template as it is says nothing yet.
assert len(flow.pull_problems({"body": template}, issues.get)) == 3
print("ok")
