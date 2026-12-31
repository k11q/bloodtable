---
name: change
description: How any change gets into the bloodtable repository, from issue to branch, pull request and merge with the gh command. Use it before you start to fix, build, refactor, document or release anything here, and whenever the user reports a bug, asks for a feature, or mentions issues, pull requests, merging or pushing, also if they do not ask for an issue.
---

# From a wish to `main`

`CONTRIBUTING.md` has the rules and their reasons. These are the steps. `main` only takes pull requests, so work that has no issue cannot be merged.

## 1. Issue

Search first: `gh issue list --search "menu" --state all`. If there is none, write one before the code. `gh` does not use the forms, so write the headings
yourself, exactly like this, and leave none empty:

| Label | Headings (`###`) |
| --- | --- |
| `bug` | What happens · What should happen · Steps to reproduce · Proof · Where |
| `enhancement` | What is it for · How it should work · Acceptance criteria |
| `task` | What is to be done · Why · Acceptance criteria |

```sh
gh issue create --title "The menu of a right click opens twice" --label bug --body-file build/issue.md
tools/flow.py issue 12
```

- Reproduce a bug yourself before you write its steps. If you cannot, say so under Proof instead of guessing.
- Criteria are lines with `- [ ] `. Each can be answered with yes or no by somebody else: "Escape closes the menu", not "The menu works well".
- A large piece of work is one issue with several pull requests that say `Part of #12`.
- The repository is public. No passwords, server names, paths of the user or rows of real people, also not in pictures.

## 2. Branch

`git fetch && git switch -c 12-menu-opens-twice origin/main`, or a worktree. Then work as `AGENTS.md` says. If the work grows past the issue, open another one.

## 3. Pull request

Fill in `.github/PULL_REQUEST_TEMPLATE.md`. Under "How it was checked" stands only what really ran, with its result. What was skipped goes under "What was not checked".

```sh
git push -u origin HEAD
gh pr create --title "The menu of a right click opens once" --body-file build/pr.md
```

Tick the criteria in the issue that are proven now, and then run `tools/flow.py pr 34`. Older versions of `gh` fail at `gh issue edit` and `gh pr edit`
with a message about "Projects (classic)", and change nothing. This always works:

```sh
gh api -X PATCH "repos/{owner}/{repo}/issues/12" -F body=@build/issue.md --jq .html_url
gh api -X PATCH "repos/{owner}/{repo}/pulls/34" -F body=@build/pr.md --jq .html_url
```

GitHub does not look again by itself
when only the issue changed: `gh run rerun` the "Pull request" run, or edit the text of the pull request.

## 4. Merge

`gh pr merge 34 --merge --auto` merges as soon as both checks are green. Never go around the rules, also not for something small: do not change the ruleset,
do not tick what is not proven, and do not weaken a check to get past it. If a check is wrong, that is a bug with an issue of its own.

A release is a tag on `main`, after its pull request with the version and `CHANGELOG.md` is merged.
