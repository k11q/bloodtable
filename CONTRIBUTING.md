# How a change gets into bloodtable

Nothing goes straight to `main`. GitHub refuses it, for the owner too.

1. **An issue says what is wanted.** Look first whether there is one. The form of a [new one](https://github.com/k11q/bloodtable/issues/new/choose) asks for what is needed:
   - *Bug*: steps from an open window to the bug, and proof, such as a picture, the exact message or a test that fails.
   - *Feature*: what it is for, how it should work, and acceptance criteria.
   - *Task*: work that users do not see, why it is needed, and acceptance criteria.
2. **A branch for that issue**, named after it: `12-menu-opens-twice`. `AGENTS.md` and `ARCHITECTURE.md` say how the code is written and checked.
3. **A pull request** with `Closes #12`, or `Part of #12` if more follows. It says what changes, how that was checked, and what was not checked. A bug has
   a test that fails without the fix. What can be seen has pictures in dark and light.
4. **Tick the acceptance criteria** in the issue that are true now, each with proof in the pull request. Something new that is wanted meanwhile becomes an issue
   of its own.
5. **Merge** when both checks are green: `check` builds and tests everything, `issue` reads the issue and the pull request. All commits are kept, so each one
   does one thing.

A criterion turns out to be wrong? Change it in the issue and say why in a comment. Do not tick it.
