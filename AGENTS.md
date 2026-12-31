# Working on bloodtable

Read `ARCHITECTURE.md` first. It says where things are and what the rules are.

Every change starts with an issue and reaches `main` through a pull request that names it, also a small one. `CONTRIBUTING.md` says how, and the skill
`change` in `.claude/skills/` has the commands.

- `. tools/env.sh` in each new shell, in the root of the repository.
- `blood check` for types, `blood lint` must have no warnings, `blood test bloodtable.edits_tests` for one group of tests.
- `./check.sh` runs everything, with real servers if Docker is running. It has to pass before a merge.
- `blood build bloodtable.main -o build/bloodtable --release` makes the program, `bin/app` the app to install.
- A test that needs a server or DuckDB begins with `@tag("local")`, or the check fails. GitHub runs the others: `blood test --skip-tag local`, about three
  minutes on a Mac. Run the two kinds apart. Mixed, they take ten times as long.
- Write the test first. A bug gets a test that fails without the fix.
- Moving, renaming and splitting get commits of their own, in which nothing behaves differently.
- Match the text around: short sentences in comments, and only for what the code cannot say.
- Never repeat a statement that may have run. Never log passwords. Never write to a server without what Safe Mode asks for.
- A change that users notice gets a line in `CHANGELOG.md`, and in `README.md` if it says how to use something.
