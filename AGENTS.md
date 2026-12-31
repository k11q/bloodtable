# Working on bloodtable

Read `ARCHITECTURE.md` first. It says where things are and what the rules are.

- `. tools/env.sh` in each new shell, in the root of the repository.
- `blood check` for types, `blood lint` must have no warnings, `blood test bloodtable.edits_tests` for one group of tests.
- `./check.sh` runs everything, with real servers if Docker is running. It has to pass before a push.
- `blood build bloodtable.main -o build/bloodtable --release` makes the program, `bin/app` the app to install.
- Write the test first. A bug gets a test that fails without the fix.
- Moving, renaming and splitting get commits of their own, in which nothing behaves differently.
- Match the text around: short sentences in comments, and only for what the code cannot say.
- Never repeat a statement that may have run. Never log passwords. Never write to a server without what Safe Mode asks for.
- A change that users notice gets a line in `CHANGELOG.md`, and in `README.md` if it says how to use something.
