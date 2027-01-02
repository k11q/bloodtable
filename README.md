# bloodtable

A native database client for macOS, written in [Blood](https://blood-lang.org).

It opens SQLite and DuckDB files, and PostgreSQL, MySQL, MariaDB, CockroachDB, TiDB, PGlite, Redis, Valkey, ClickHouse, Trino, Cassandra, ScyllaDB, libSQL, Turso, Cloudflare D1, Microsoft SQL Server, Oracle, MongoDB, DynamoDB, Convex, etcd, Neo4j, InfluxDB, Elasticsearch and OpenSearch databases,
lists their tables, shows their rows, and runs SQL from an editor. You can also edit, add and delete rows in the grid. Nothing is
written until you save, and a save applies all of your changes or none of them, except in Redis, Valkey, ClickHouse, Cassandra, ScyllaDB and Elasticsearch (see below).

Before anything changes, the app shows you the SQL and asks. Each connection can also ask before
everything, ask only before something that removes a lot, or be read-only, which the server itself
then enforces. TiDB, Redis, Valkey, SQL Server, Oracle, libSQL, D1, MongoDB, DynamoDB, etcd, InfluxDB, Elasticsearch, Trino, Cassandra and ScyllaDB cannot, so there only the app does. Asking goes by the text of a statement, so a query that calls a function which changes
data is not noticed.

Early development. Blood's TLS and cryptography have not been audited, so do not use this for
servers that matter.

## Install

The [releases](https://github.com/k11q/bloodtable/releases) have these files, each with its checksum:

| File | For |
| --- | --- |
| `bloodtable-macos-arm64.dmg` | A Mac with Apple silicon. Open it, and drag the app to **Applications** |
| `bloodtable-macos-arm64.zip` | The same app, for the line below, Homebrew and updates |
| `bloodtable-linux-x86_64.deb` | Ubuntu 24.04 or later, Debian 13 or later |
| `bloodtable-linux-x86_64.rpm` | Fedora, and others with `.rpm` and glibc 2.38 or later, such as openSUSE Tumbleweed |
| `bloodtable-linux-x86_64.AppImage` | Any other Linux with glibc 2.38 or later, such as Arch. One file that starts without being installed |
| `bloodtable-linux-x86_64.tar.gz` | The same as a folder |
| `bloodtable-windows-x86_64-setup.exe` | Windows 10 or later on x86-64, only tried on Windows Server 2025. Installs the app for you alone. **Windows** below says what Windows warns about |
| `bloodtable-windows-x86_64.zip` | The same as a folder |

On a Mac, it needs macOS 15 or later on Apple silicon. This installs the newest release, and can also update it:

```sh
curl -fsSL https://raw.githubusercontent.com/k11q/bloodtable/main/packaging/install.sh | sh
```

It checks the download, puts the app into `/Applications`, or `~/Applications` if you may not write there, and never asks for your Mac's password.

With Homebrew, it is `brew install k11q/tap/bloodtable`, and `brew upgrade bloodtable` for a newer one.

You can also download the `.dmg`. The app has no certificate from Apple, so macOS blocks
such a copy the first time: open **System Settings**, **Privacy & Security**, and press **Open Anyway**. The line above avoids that.

Once a day, the app in Applications asks GitHub for the newest version. It sends nothing about you, and you can turn that off in the settings.
A card at the bottom right then tells of it. **Update…** there or **Check for Updates…** in the app's menu shows what is new, and installs it after a click.
**Later** hides the card until the next day or a newer version. The app asks about unsaved work, and starts again with the connections that were open.
**Updates** in Settings, General, can also download it beforehand, so that only the restart is left, or never look. After any update, macOS asks once for
each saved password, when it is first needed, because without a certificate the new version is another app to it.
Choose **Always Allow**.

The app only installs an update that is signed with a key that is not on GitHub, so whoever takes over the GitHub account cannot send you one. If that key is ever
lost, no update can be signed any more, and everybody has to install the app once by hand. The line above, a download from the releases and Homebrew do not check that
signature: they trust GitHub and the encrypted connection to it.

The app also opens database, SQL, CSV, TSV, JSON and Excel files from the Finder, with **Open With**. A file with connections that you exported starts
their import.

**Copy link**, in the menu of a connection, a table or a query, makes a `bloodtable://` link for a wiki, a ticket or a chat. It has the name of the connection, and
no address, user, password or path. A table that you see with a filter takes the filter along, and a query its SQL, so look at what is in them before you share a link.
Whoever opens it needs a saved connection with the same name. The app shows all that the link wants and waits for a click. SQL opens in a new tab and never runs by itself.

| Link | Leads to |
| --- | --- |
| `bloodtable://open?connection=Shop` | The saved connection, and with `&database=other` another database there |
| `…&schema=public&table=orders` | A table. `&filter=` can have conditions as JSON: `{"conditions":[{"column":"total","compare":"Greater","value":"5"}]}` |
| `…&name=Late&sql=select%201` | A new tab with this SQL |
| `bloodtable://settings/data` | A page of the settings: `general`, `appearance`, `editor`, `data`, `connections`, `ai-apps` or `keys` |

**Copy link that adds it elsewhere** has the address of the server instead, without the password, for a colleague who does not have the connection yet. Such a link, or an
address like `postgres://` that another app hands over, only fills in the form, or says that the server is saved already. Nothing connects before you press a button.

## Linux

This is an early version for x86-64 and glibc 2.38 or later. Ubuntu 24.04 and Fedora 45 were tried. On Ubuntu and Debian:

```sh
curl -fLO https://github.com/k11q/bloodtable/releases/latest/download/bloodtable-linux-x86_64.deb
curl -fL https://github.com/k11q/bloodtable/releases/latest/download/bloodtable-linux-x86_64.deb.sha256 | sha256sum -c
sudo apt install ./bloodtable-linux-x86_64.deb             # the same again for a newer one
sudo apt remove bloodtable                                 # keeps your settings and passwords
```

On Fedora, download the `.rpm` in the same way. Then it is `sudo dnf install ./bloodtable-linux-x86_64.rpm`, and `sudo dnf remove bloodtable`.

The AppImage and the `.tar.gz` need no installation. They use libraries that a desktop has, and bring only the one for drawing:

```sh
chmod +x bloodtable-linux-x86_64.AppImage && ./bloodtable-linux-x86_64.AppImage
tar -xf bloodtable-linux-x86_64.tar.gz && bloodtable/bloodtable
```

The AppImage needs `fusermount3`, from the package `fuse3`, but not FUSE 2. Without it, start it with `--appimage-extract-and-run`.
The folder has an entry for the menu, `bloodtable.desktop`, which expects `bloodtable` in your `PATH`.

Once a day, the app looks for a newer version, if **Updates** in Settings, General, allows it, and shows its page. It does not install it. The checksum finds a
damaged download. The files themselves are not signed, so that does not protect you from somebody who takes over the GitHub account.

`.github/workflows/linux.yml` has all that is needed to build it, and `packaging/linux/packages.sh` makes the files.

- The keys are written as words there, and Control and Alt take the place of ⌘ and ⌥: ⇧⌘O is Ctrl+Shift+O. No shortcut needs the Super key. There is no menu bar: the search finds all commands, and **Keyboard Shortcuts** lists them
- These have another key, because the desktop has theirs, or other apps use one that people know:

  | | |
  | --- | --- |
  | Previous, next tab | Ctrl+Page Up, Ctrl+Page Down |
  | Last used tab, the one used longest ago | Ctrl+Tab, Ctrl+Shift+Tab. They go there at once, without the list |
  | Previous, next connection | Ctrl+Alt+Page Up, Ctrl+Alt+Page Down |
  | Back, forward | Ctrl+Alt+, and Ctrl+Alt+. |
  | Find and replace | Ctrl+H |
  | Redo | Ctrl+Y, and Ctrl+Shift+Z |
  | Suggest what comes next | Ctrl+Space |
  | Previous, next statement | Alt+Page Up, Alt+Page Down |
  | First, last page | Ctrl+Home, Ctrl+End |
  | Move by words, delete a word | Ctrl with an arrow, Backspace or Delete |

- In a terminal, Control and a letter reach the program. The app has Ctrl+Shift+C, V and A to copy, paste and select all, Ctrl+Shift+F to find and Ctrl+Shift+W to close the tab. Alt is always Meta
- With Vim or Emacs keys, Control belongs to them in the editor, such as Ctrl+R and Ctrl+W, and the app gets what they do not know. Ctrl+Q always quits the app, so neither they nor a terminal get it
- Passwords are kept by the keyring of the desktop, where these pages say Keychain. GNOME Keyring was tried. KWallet and KeePassXC offer the same service, and were not. If it is locked, the desktop asks you to unlock it. If you do not, the app asks for the password
- Without a keyring, the app says so and asks for passwords each time. They are never written into a file, but can come from a variable, a file or a command. Sentinels with their own password then do not work
- The files of the app are in `~/.config/bloodtable`, or where `XDG_CONFIG_HOME` says
- On GNOME, the window opens through X11, because it would have no title bar with Wayland yet. On a screen that is scaled by a fraction, such as 150%, it can look a little blurred. With `BLOODTABLE_WAYLAND=1` it uses Wayland anyway
- Choosing files needs `zenity`, which Fedora does not have from the start and the `.rpm` brings along, opening pages `xdg-open`, and notifications `notify-send`
- Symbols are drawings of our own font, which the app writes to `~/.cache/bloodtable`, or where `XDG_CACHE_HOME` says. An SVG in a cell is drawn if it
  has only shapes: one with text, pictures, styles or filters stays text
- Runs by the clock, the lock, the `bloodtable` command, Kerberos, PNG and PDF of pictures, and dragging to and from other apps only work on a Mac

## Windows

This is an early version for x86-64, and nobody has used it there for real work. It was only tried by a machine of GitHub with Windows Server 2025, and not by hand
on Windows 11.

`bloodtable-windows-x86_64-setup.exe` installs the app for you alone, without an administrator, and puts it into the Start menu. For a newer one, close the app and run
it in the same way. To remove it, close the app, and open **Settings**, **Apps**, **Installed apps**. Your settings and passwords stay. The `.zip` needs no
installation: unpack it, and start `bloodtable.exe` in its folder.

**Windows warns about both.** They have no certificate, which costs money each year, so Windows does not know who made them. It says "Windows protected your PC" and
"Unknown publisher". If you trust the file, press **More info** and then **Run anyway**. That a file is the one from the releases, you can see by its checksum:
`Get-FileHash bloodtable-windows-x86_64-setup.exe` in PowerShell has to show what is in its `.sha256`. That does not protect you from somebody who takes over the
GitHub account. Where Smart App Control is on, or a company decides what runs, there may be no **Run anyway**.

Once a day, the app looks for a newer version, if **Updates** in Settings, General, allows it, and shows its page. It does not install it.

`.github/workflows/windows.yml` builds it, `packaging/windows/packages.sh` makes the files, and `tools/windows.sh` tries them and takes pictures. The keys are those
of **Linux** above.

- Passwords and tokens are kept by the Credential Manager, where these pages say Keychain. They belong to your account of Windows, stay on this computer, and are never
  written into a file of the app. Other programs that you run can read them there. It takes 2560 bytes at most, and the app refuses what is longer. If you change one there
  by hand, the app cannot read it: remove it there, and type it in the app again
- The files of the app are in `%APPDATA%\bloodtable`, and what it can make again is in `%LOCALAPPDATA%\bloodtable`. They have the rights of those folders, so that only
  you, administrators and Windows itself can read them. The app does not check the rights of a `pgpass.conf`
- A command of a connection starts only programs that end with `.exe`, and its paths need `/`, because a backslash is a sign of its own there, as in a shell
- SQLite is the one that comes with Windows. DuckDB files cannot be opened yet
- Not there yet: terminals, the `bloodtable` command, AI apps, Unix sockets, Kerberos, runs by the clock, notifications, fonts beyond the four that
  come with Windows, and following light and dark. What only works on a Mac, as **Linux** says, does not work here either

## Build

Needs Blood 0.0.25 and `brew install llvm`. `bin/app` makes `build/bloodtable.app`. For the program alone:

```sh
. tools/env.sh
blood pkg fetch                                            # once
blood build bloodtable.main -o build/bloodtable --release
build/bloodtable                                           # or with a file or an address:
build/bloodtable shop.db
build/bloodtable postgres://user@localhost/shop
build/bloodtable mysql://user@localhost/shop
build/bloodtable "Shop production" report.sql              # a saved connection, and a file for a tab, also .dbml or .board
```

**Use in Terminal…** in the Help menu shows the line that makes `bloodtable` a command there.

Without one, the app starts with your saved connections. Double-click one or press Return to open it, and right-click it
for everything else. **Sample database** opens a small shop to look around in. The app makes that file once, next to its
own, and **Help** can reset it. **New connection**, below the list, asks for the kind of database first, or takes a whole address there and fills in the form from it.
You can also paste an address into **Host**, and **Undo** takes that back. Press **Test** to try it before you save. Passwords go
in your Keychain. The app can also ask every time, or take the password from an environment variable, a
file, `~/.pgpass`, or a command such as `op read op://Work/Shop/password`. It looks there each time it
connects, waits up to 30 seconds for a command, and runs one only after you have agreed to it. In a command,
`{host}`, `{port}`, `{user}` and `{database}` become those of the connection. **Test source** below it only looks whether a
password is there, and never shows it.

For PostgreSQL, MySQL and SQL Server in Azure, choose **Entra** to log in with Microsoft Entra. The app shows a code, you type it on Microsoft's page in the
browser, and then it connects, always encrypted. The login is kept in the Keychain, so that the code is only needed again once it has ended. The user is your
name in the database, such as `me@example.com`. Some organizations do not allow logins with a code. Azure in China and for the US government is left out.

For PostgreSQL, **Kerberos** uses the ticket that `kinit` or the network of your company gave you, and never a password. The host has to be the name that the
ticket is for, and the service has to be called `postgres`, as usual. Kerberos only logs you in: what is encrypted is up to **Encryption**.

The other details are in
`~/Library/Application Support/bloodtable/connections.json`. **Same as another connection** in
the form uses what the other one has, so that you change a password or an
SSH server only once. If you change where a connection goes,
its saved password is deleted, so that it cannot reach another server.

**Import…**, in the menu of **+** above the list, takes over the connections of TablePlus, Sequel Ace, DBeaver, DataGrip and other JetBrains apps,
Beekeeper Studio, MySQL Workbench, and Navicat (from **Export Connections**). It also finds databases in a project
folder: in `.env` and compose files, and in the settings of Rails, Prisma, WordPress, Spring, .NET and Wrangler. You choose what to
keep before anything is saved. With **Passwords too**, those of the app come along. If they are in the Keychain, macOS asks you about
each one. Saved queries come along from Beekeeper Studio and DBeaver. SSH keys that TablePlus copied have to be chosen again.
What you have already is marked, and you can skip it, add a copy, or replace the old one, which keeps its group, tags and safety.

**Amazon Web Services** in that menu lists the RDS and Aurora databases of an account. Choose a profile of `~/.aws` and some regions. The app
reads the keys of the profile for each search and never keeps them. A profile that logs in with SSO or a role needs the AWS CLI, and if its login has ended, the app
offers to log in with the browser, also when you connect. With **AWS IAM**, the AWS CLI gets a new password each time you connect. The app
also downloads the certificates that AWS signs its databases with, because macOS does not know them. Regions in China and those for the US government are left out.

**Export…** in the menu of a connection, or **Export Connections…** for all in the list, writes a file for another Mac or a colleague, which **Import…**
reads. Saved queries can go along. With a password for the file, all of it is encrypted, and only then are saved passwords in it. Without that password
nobody can open it, also not you. When such a file would run something, the app shows it and asks.

A **folder of such files** can stay linked, from the same menu as the other imports. Its connections are in the list and follow the files, but only those that are not
encrypted. You can open them or add them to your own, but not change them, and nothing in the files can run something on your Mac.

Under **Advanced**, a connection can have SQL that runs right after connecting, without asking, and again each time a lost
connection comes back. If it fails, the connection does not open. In a read-only connection, it may only read and change
settings. There are also time limits for connecting, and for each statement where the server can do it: not for
SQL Server, Redis and PGlite. MySQL and TiDB only stop queries. The settings have limits for all connections without their own.
**Large values** says how many bytes of a value come with its row, up to 100,000. The rest is read when you open it. A SQLite or DuckDB file can open others
with it under **Attached databases**, so that SQL uses the tables of all of them, such as `old.orders`.

PostgreSQL and MongoDB can have **Other hosts** under **Network**. If a PostgreSQL server does not answer, the next one is tried, and a connection that may
change data prefers the server that takes changes. For PostgreSQL that only works without a tunnel or a proxy. See [Several servers](#several-servers) for the rest.

With SSH, **Socket there** leads to a socket on the server, such as `/run/postgresql/.s.PGSQL.5432`, instead of a host and port.

A SQLite file on this Mac can load **Extensions**, `.dylib` files with more functions for SQL. They can do everything that you can do on your Mac. A file that you
choose in the form counts as approved. The app asks about any other one, such as one of an import, and asks again when a file changes.

While it connects, the app shows each step and how long it takes, and you can cancel. If it fails, it says why in plain
words, with the exact message of the server to copy. You can type a wrong password again right there, or go to the
field that is wrong. The app can remember a password that it asks for in your Keychain, but only once it worked. Codes
are never saved.

Up to 16 connections can be open, each in its own tab. If a server goes away, a bar says so. The app keeps your rows,
SQL and unsaved changes, and tries to connect again for about 8 minutes, or at once with **Reconnect now**. It never repeats
a statement that was running. If a statement does not react to **Stop**, press it again to connect anew. **Disconnect**, in
the Database menu and in the list, lets go of the server and leaves everything on screen, and **Connect** brings it back.

Through an SSH tunnel or a SOCKS proxy, the menu of the connection also has how much was received and sent. That is what the database gave
and got, without what SSH adds. Each new connection starts again from zero.

Under **General**, a connection can have a colour, an icon, an environment, tags, and a group such as `Client A/Internal`. Without
an icon of its own, it has the logo of its database. The
search finds all of these. Right-click a tag beside the list to rename it, give it a colour, or take it off all connections. Groups are inside each other in the list, with their number of connections. The menu of a connection moves it to
a group, sets its tags or renames it, and the menu of a group renames, moves or removes the group. Click with Command or
Shift to select several connections, and with Command to choose several tags at the left. You can also drag connections and groups to another group, and
connections to the favourites. A **project** is for all that belongs together: choose one above the list to see only that. The menu of a connection moves
it to a project, and the same menu above the list orders, renames and deletes them. After moving or tagging there is an **Undo**.
Sort the list by **Own order**, and you can drag a connection between two others. A line shows where it lands, and the order is kept.
With **Lock when you are away** in the settings, all windows are hidden after some minutes without a key or the pointer, until Touch ID or the
password of the Mac unlocks them. **Lock Now** (⌃⌘L) does it at once. It stays locked if you quit the app and open it again. What runs goes on, and AI apps keep what you allowed them. The lock keeps
people away from your windows. It does not encrypt anything, and other programs of your account are not kept out.

Removing a connection also removes its password, saved queries and history, and says how many. If the file with the connections cannot be read,
the app says why and leaves it alone.

An address given this way is visible to other programs on your Mac, so type one that has a password
into the app instead.

| Key | Action |
|---|---|
| Command-N | New connection |
| Command-L | Show the saved connections |
| Command-Delete, in the list of connections | Ask to remove the selected ones |
| Control-Command-Up and Down | Go to the open connection before or after |
| Command-O | Open a SQLite or DuckDB file, or a `.sql` or `.dbml` file in a tab |
| Command-Return | Run the selected SQL, or the statement at the cursor |
| Shift-Command-Return | Run everything in the editor |
| Option-Command-Return | Run without the limit of 10,000 rows |
| Control-Command-Return | Run the statement at the cursor, and go to the next |
| Control-Command-Left and Right | Go to the statement before or after |
| Option-Command-E | Explain the statement at the cursor. With Shift, PostgreSQL runs and measures it |
| Command-Period | Stop the running statement |
| Return, double-click, or just typing | Edit a cell. Return keeps the change, Tab and Shift-Tab also go on to the next cell or the one before, Escape drops it. A column that can only have some values, such as true and false, shows them in a menu instead, unless you type |
| Command-Z, Shift-Command-Z | Undo and redo changes of rows, or of text while you write. It works in a structure too |
| Shift-Command-P | See every change of the rows and all SQL that a save will run |
| Shift-Command-N, Shift-Command-D | Add an empty row, or a copy of the selected ones without the key that the database makes |
| Command-V | Paste one value into all selected cells, or cells from a spreadsheet from the first selected one on. Rows past the last one are added. An empty cell is NULL, or the default in a new row |
| Option-Command-N | Set the selected cells to NULL. The menu Data also has empty text and the default |
| Backspace or Delete | Delete the selected rows when saving. Again keeps them |
| Click a value in the panel with the whole row | Change it there for all selected rows |
| Space | Show or hide the panel with the whole row. On a foreign key, look at the row that it means |
| Option-Return | Edit a cell with more room. Text with several lines opens there by itself |
| Control-Space or Option-Escape | Show what can come next. Return or Tab takes it |
| Command-F, Option-Command-F | Find, or find and replace. Command-G goes to the next place, with Shift back. In rows, Command-F finds in those that are loaded |
| Shift-Command-L | Format the selected SQL, or all of it |
| Command-/ | Turn lines into comments and back |
| Command-] and [ | Move the selected lines right or left. Tab and Shift-Tab do the same if there are several |
| Shift-Command-D, Shift-Command-K | While you write SQL, duplicate or delete the selected lines |
| Option-click, Option-drag | While you write SQL, add a caret, or select a block of columns. Escape goes back to one caret |
| Control-Shift-Up and Down | Add a caret in the line above or below |
| Control-G, Control-Command-G | Select the next same text too, or all of them |
| Option-Command-Left | Fold the part of the SQL with the caret, or open it. With Shift, all parts. Shift-Option-Command-Right opens all |
| Command-Backspace, Option-Forward Delete | Delete to the start of the line, or the next word |
| Command-E | Find the selected text |
| Option-Up and Down | Move the selected lines up or down |
| Option-Command-R | Hide the results, or show them again |
| Control-Option-Up and Down | Move the line between the editor and the results. A double-click on it moves it back |
| Command-S | Save changed rows, a changed structure, the `.sql` file or the saved query of the tab, or name a new query. Marked tables come after those |
| Shift-Command-S | Save the SQL of the tab as a `.sql` file, and stay with that file |
| Option-Command-1 to 5 | Show data, structure, the rows as JSON, a chart or a map |
| Option-Command-I | Show the whole row beside the grid |
| Option-Shift-Command-D | Show who is connected to the server |
| Option-Shift-Command-U | Show its users and roles |
| Control-Command-] and [ | Go to the row that a foreign key means, and back |
| Command-T, Command-W | Open or close a tab. Shift-Command-T brings the last closed one back |
| Control-Tab | Go back to the tab you used last. Hold Control for the list of all tabs, also those of other connections, and press Tab to go on or Shift-Tab to go back in it |
| Shift-Command-[ and ] | Go to the tab before or after. Command-1 to 8 go to a place, Command-9 to the last |
| Option-Command-[ and ] | Show the result before or after |
| Option-Command-P, Option-Command-W | Pin or close the shown result |
| Command-[ and ] | Show the page of a table before or after, in a tab without SQL |
| Command-R | Load the list of tables and the shown table again. Unsaved changes stay, and no query runs again |
| Control-Option-Command-F | Filter the list of tables. Arrows and Return open one, Command-Return in a new tab, Escape clears |
| Command-click, Shift-click | Select several tables in the list |
| Shift-Command-O | Find a table, a saved query, an earlier one or a command of the menu bar |
| Command-K | Switch to another database of this server |
| Control-Command-C | Switch to another connection, open or saved |
| Command-1 to 6, in the search window | Search everything, tables, queries, the history, databases or connections |
| Command-Return, in the search window | Open the table in a new tab |
| Control-Command-4 | Search a text in all tables |
| Control-Command-1 to 3 | Show the tables, the saved queries or the history in the sidebar |
| Command-Y | Show the history |
| Command-D | Save the query under a name |
| Shift-Command-F | Show or hide the filter |
| Shift-click, Shift with arrows, or dragging | Select several cells. Command-A selects all |
| Command-click, also with a drag | Add cells or rows to the selection, or take them away. Everything that works on a selection works on all blocks. A copy has the rows in order and only the selected columns, empty where nothing is selected. Escape goes back to one cell |
| Shift-Space | Select the whole rows |
| Space | Turn yes and no around in all selected cells |
| Command-C | Copy the selected cells. Whole rows can be copied as CSV, JSON, SQL and more, as you choose in the settings |
| Shift-Command-E | Copy in another format, export or import |
| Command-Comma | Settings |
| Option-Command-/ | Show all keys |

The menu bar has the same commands. You can give every command there another key, or none, under **Keys** in the settings.
**Services** in the app's menu gives the selected SQL to other apps, for example into a new note.

The search in the settings looks through all of them, **Reset this page** gives one page its usual values again, and **Reset all…** does it everywhere. SQL and data can have
their own fonts. Dates can be shown in another form, without changing what you copy or save. Under **Data** you also
choose the text that is shown for NULL, whether rows have numbers, whether selecting a row opens the panel at the side, whether a JSON value
opens as a tree or as text, what copying whole rows gives, up to how many rows a table is counted by itself, how many results of a run
are kept, and whether the smallest or the largest key comes first. Something that takes longer than 20 seconds sends a notification when it ends, if you
use another app meanwhile. You can choose another time, or never.

## Tabs, results and queries

Each connection has its own tabs. A click on a table opens it with a slanted title, and the next table takes its
place. Double-click the table or its tab to keep it. It also stays once you sort, filter, edit or pin it.

Right-click a tab, or press **⌄** at the right, to pin, duplicate, name or close it. Pinned tabs stay when you close
the others. You can also double-click the tab of a query to name it, and clear the name to get the old one back.

Closing a tab asks about changes that are not saved, and about SQL that is neither saved nor ran. Closing a
connection asks about SQL only if it would not come back.

A connection runs one thing at a time, but you can read and write in other tabs meanwhile. The tabs of
a saved connection come back when you open it again, without their rows and unsaved changes. When the app starts, the connections
of the last time come back too, and each one connects once you look at it. The settings turn that off.

A tab or a connection can have a window of its own: drag it well off its bar, or choose **Move to a new window** in its menu. The tab gets another
connection to the same server there, and must have nothing unsaved or running. DuckDB opens a file only once, so its tabs stay. A saved connection has
**Open in a new window** in the list. One that is open elsewhere already brings that window forward. Closing one of several windows closes its
connections. Quitting asks once if several windows would lose something, and then leads through them if you want.
**Data > Open Value in Its Own Window** does the same for one value. What you change there goes to the grid, and is saved with it.

**Data > Reload by Itself** reads the shown table again every few seconds, or a query that only reads. It waits while you have unsaved
changes, and ends when you show something else in the tab.

If closing the window or quitting would lose something, the app lists it first and asks: unsaved changes, open
transactions, statements and imports that still run, and SQL that it does not keep.

If you run several queries, each has its own result, named after the comment above it or its table. Pin
a result to keep it when you run something else, or right-click on it for more. A long result shows its first
rows, and **Load all** at the bottom runs the query again for all of them.

**Compare with…** in the menu of a result shows what is different between it and another one, also a pinned one or one of another
tab: rows that only one of them has, and those with other values. Choose the columns that name a row, or compare whole rows.

If a query fails, what the server said takes the place of the rows. **Show in the editor**, or **Failed at line …** beside Run, selects the part it
is about, if the server says that, and **Copy** takes the message and the statement. If Read-only refused it, **Change Safe Mode…** is
there too. A table whose rows did not come has **Try again** and **Edit filter**. Nothing runs a second time by itself.

A `.sql` file has a • before its name while it has unsaved changes. If another app changed or deleted the file, saving asks first.
When you come back to the window, a changed file loads again if you wrote nothing in the meantime.
The same • is there for a saved query that you changed. Command-S writes to it, and **Save as New** in the window of Command-D
makes another one.

The sidebar shows the tables, your **saved queries** or what ran. The database above the filter is the one they are about, and a click on it changes
it. The menu beside the filter of the tables makes, imports, exports and backs up. A click on a query opens it without running it, in a tab that the next
click takes over. A double click keeps that tab, and so does writing or running something there. The menu beside the filter starts a query, saves the one in the editor or links a folder. The menu of a query also puts it into the editor, runs it, or moves it to a folder. The folder is set where a query is saved. Right-click a folder to rename it,
to have its queries in all connections, or to remove it with or without them. Tables can be in folders too: drag them there, or choose **Move to folder…** in the menu of a table.
The partitions of a PostgreSQL table are folded below it. **View > List of Tables** can leave them out.
**View > List of Tables > Show All Databases** adds the other databases of the server below the tables. One opens as a tab of its own.
A query moves to another connection with **Move to connection…** in the menu of its tab. It does not run there by itself.
The **history** lists what you ran by day, with the error or the number of rows of each run. Its menu shows only failed runs, those of
some days or those of all connections, and pauses the history or clears it, or only what is listed. A line above the list says what is left out. **Show all of it…** in the menu of a run
has its whole SQL. A saved query keeps its last 20 texts: **Earlier versions…** in its menu shows them beside what it is now, and goes back to one.
**Revert To…** in the menu File does the same for the text in the open tab: undo brings the other text back, and only saving changes the saved query. A tab that was never saved has no earlier texts, but what it ran is in the history.

**Search** looks through tables, saved queries and the history, and switches databases and connections. Some letters of
a name in their order are enough: `ordit` finds `order_items`. Before you type, it shows what you opened last. A query
that you pick opens in a tab and does not run by itself. Right-click a result for its structure, to copy it, or to
rename or delete a saved query. The history keeps the last 10,000 runs. Your queries, history and tabs are in
files beside `connections.json` that only you can read. SQL with a word such as `password` in it goes
neither into the history nor into the file of tabs, but it does go into a query that you save.

**Search All Tables**, in the Navigate menu, looks for a text in the values of the tables that you choose. It reads them one after
another over a connection of its own, which cannot change anything, and shows the first five rows of each while it runs. Click one, or go to
it with the arrows and press Return, to open its table with this filter. Large tables are slow and keep the server busy, so each gets ten seconds, and
**Stop** keeps what was found. Tables that could not be searched are listed with the reason. Bytes and shapes are left out.
MongoDB looks in the fields of the first 20 documents, and Elasticsearch for whole words. A DuckDB file, or a SQLite file on a server, is
searched over the connection that you use, so other queries wait. It is not there for Redis and PGlite, nor if the SSH server
wants a new code for each connection.

## Look after a server

**Server Activity**, in the Database menu, shows who is connected, what they run and what waits for what. It looks again
every five seconds while you see it, over a connection of its own, and leaves nothing in the history. You can filter the list, stop a
statement or end a session, except those of this app. SQL Server can only end sessions, and ClickHouse and MongoDB can
only stop statements.

Above the list are the numbers that each server knows about itself, such as connections, statements in a second, cache hits and the size
of the database. **Slow queries** has what runs for more than a second, and for Redis its log of slow commands. A right click copies rows
as CSV, JSON or Markdown.

### Debug a function

**Debug…** is beside **Write a call…** in the tab of a PostgreSQL function or procedure in PL/pgSQL. It asks for the arguments, and stops at the
first line. From there, **Step over** (F6) goes to the next line, **Step into** (F7) goes into a function that is called, and **Continue** (F8) goes on
to the next breakpoint or the end. A click beside the number of a line sets a breakpoint. Beside the text are the variables and the calls: click one
to see where it stands.

The function really runs, so Safe Mode asks first, and a read-only connection cannot start it. All of it is one transaction: what it did is kept once it
finishes. **Stop**, an error, and closing the tab, the connection or the app undo it. Meanwhile it holds its locks, so others may wait
for it. What is outside of a transaction stays, such as the next number of a sequence.

The server needs the extension `pldbgapi`. If it is missing, the app says what to do, with a statement to copy. An administrator installs the package
`pldebugger`, such as `postgresql-17-pldebugger`, adds `plugin_debugger` to `shared_preload_libraries`, restarts the server, and runs
`create extension pldbgapi` in the database.

- A procedure that commits or rolls back by itself ends with an error there, and nothing is kept.
- A trigger function cannot be started alone. Debug a function that changes the table, and step into it.
- Variables can be read but not changed, and records are not among them. **Hidden values** do not hide them.
- With breakpoints, **Continue** steps through every line on the server, so a long loop is slower.
- It needs two connections, and a third one for a moment to end a busy function. Where SSH asks for a code each time, it cannot start.

### Boards

**Tiles**, in the same tab, shows saved queries as a board: numbers, bars, stacked bars, lines, areas, rings, heat maps, funnels and tables.
What fits is guessed from the columns, and the menu of a tile changes it. A number compares itself with the row of the day before, or with
the next column. SQLite files have a board too, under **Board** in the Database menu.

Drag the title of a tile to move it, and its corner to change its size. With the keyboard, the arrows go from tile to tile, with ⌥ they
move the tile and with ⇧ they change its size. Return opens its menu, Delete removes it, and ⌘Z takes back any change of the board.

A name such as `:country` in the queries is a filter above the tiles. It goes into each query that has this name, as a value and never as
SQL, and the other tiles say that they are not filtered by it. Two names such as `:placed_from` and `:placed_to` are one range of days,
such as `last 30 days` or `2026-12-01 to 2026-12-31`. A filter that is empty is NULL, and the end of a range is the day after its last:

```sql
select placed_at::date as day, count(*) from orders
where (:country is null or country = :country)
  and (:placed_from is null or placed_at >= :placed_from) and (:placed_to is null or placed_at < :placed_to)
group by 1
```

Tiles run one after the other over a connection that may only read, only while you see them, and stop after 30 seconds. Only a single
statement that reads can be a tile, and a connection that asks before everything asks you once first. A tile says when its rows are from,
and keeps them if it cannot refresh.

The **…** menu exports the board as PNG, PDF or SVG, and saves it as a `.board` file, which is text for Git:

```
board "Shop"

filter placed days "last 30 days"

tile "Orders per day"
  show line
  size 2 x 1
  every 300
  sql
    select day, orders from orders_per_day where day >= :placed_from and day < :placed_to
```

**Open File…**, dropping it on the window and a linked folder open such a file. You see all of it first, and nothing runs before you add it. A file
with a statement that does not only read, or with what looks like a password, is refused, with the line that is wrong.

**Live Messages…**, in the Database menu, listens to channels of PostgreSQL, Redis and Valkey, and shows each message as it comes, over a
connection of its own. The list can be paused, filtered, cleared, copied and exported, a list that was cleared comes back with **Undo** until the next message, and a JSON payload is laid out to read. It keeps
the last 10,000 messages or 16 MB, and says how many older ones it dropped. A lost connection comes back by itself, and a row
shows where messages can be missing. You can also send a message, which follows the safety of the connection.

A tab can also be a terminal. That is off until you turn on **Terminal tabs** in the settings, where **File > Terminal…** leads. Then **New Terminal Tab** (⌃⌘T) opens your
login shell, **Open in psql** in the Database menu opens the database's own client, signed in to the connection, and **Open SSH Shell** a
shell on the SSH server that leads to the database, also while the database is down. **Run File in psql** in the Query menu runs all the text
of a tab. The clients are `psql`, `mysql`, `mariadb`, `redis-cli`, `mongosh` and `sqlite3`. Only the last comes with macOS, and you install the
others yourself. A password is never on a command line: psql and mysql read it from a file that only you can read and that goes when the client ends, and `redis-cli` gets it in
its environment, which macOS shows only to you and to root. `mongosh` and `ssh` ask you. Safe Mode cannot see what you type there, so it asks
once before, and a read-only connection has no client and no SSH shell. What a program writes cannot touch the clipboard, open a link or
press a key, and pasting several lines asks first.

**Users and Roles** is for PostgreSQL, MySQL and MariaDB. It creates and drops users, changes passwords, and gives and
takes rights on databases, schemas and tables. You see the SQL while you fill in the form, with dots for a password. Changes gather
in a list at the bottom, where you review all of them before they run. PostgreSQL only
gets a scrambled form of the password, so that must be made of English letters, digits and signs.

**This Database…** in the Database menu makes the open database a favourite, for development, staging or production if you like. Its name in
the menu of the connection in the bar at the top then says so.

**Databases…** and **Schemas…** in the Database menu list them, and make, rename and drop them. Two clicks open a database. PostgreSQL, CockroachDB,
ClickHouse and SQL Server can rename a database, and MySQL, MariaDB and TiDB cannot. Schemas are for PostgreSQL,
CockroachDB, SQL Server and DuckDB. PostgreSQL also changes their owner and comment. You see the SQL before it runs. To drop
one, type its name. What is in a schema only goes with it if you switch that on. The form of a PostgreSQL schema also says which roles
may use it and create in it. The open database cannot be renamed or
dropped, so open another one first.

**Maintenance…** in the menu of a table cleans up: Vacuum, Analyze and Reindex in PostgreSQL, Optimize, Check and Analyze in
MySQL and MariaDB, Analyze in CockroachDB and TiDB, Optimize in ClickHouse, and statistics and indexes in SQL Server. It can
go on while its window is hidden, and be stopped. **Refresh…** fills a materialized view of PostgreSQL or CockroachDB again.

**Table Health**, in the Database menu, looks for problems in the tables of PostgreSQL, MySQL and MariaDB: indexes that are not used or are there
twice, tables without a primary key, foreign keys without an index, many dead rows, missing statistics, broken indexes, numbers that run
out, empty space and old table types. Each comes with SQL that fixes it, which the app shows, copies or opens in the editor, but never runs.
You can ignore a finding, save the list or all fixes, and see what was solved since. A check that the server cannot do says why.

**Query Insights** counts the queries in the history of this Mac: which ran most, which take the most time, which became slower, and which fail.
Queries that only differ in their values are one.

## Run by the clock

Backups and saved queries can run by themselves, also while bloodtable is closed. Choose **Run by the clock…** in the menu of a saved query, or **By the clock…** where you back up databases. For a file with a database, it is **Back Up by the Clock…** in the File menu. **Runs by the Clock…** there lists all schedules and what came of each run.

- A run is every hour, every day, on some days of the week, or on a day of the month. Times end with 0 or 5 minutes. In a month without that day, it is the last day
- A query becomes a CSV, JSON or Excel file. A backup is one SQL file for each database
- Only your account can read the files. After a run that worked, the oldest files of that schedule are deleted, down to the number that you keep. A file that was changed since stays, and so does everything else in the folder
- A query may only read. This is checked in its text, and the connection is opened so that the server refuses changes, where the server can do that. SQL Server and Oracle cannot, so queries there do not run by the clock
- A failure sends a notification, and a button shows it in the app until you look. The exact error is in **Past runs**

What it cannot do:

- The Mac must be on, and you logged in. If it sleeps at that time, the run is made up once when it wakes up
- The app must be in an Applications folder. If you move it, open it once
- After an update, macOS asks once whether the new version may read a saved password. Until then, runs that need it fail and say so. Choose **Allow password…** in the list, and then **Always Allow**
- A connection that asks for its password each time, or that hides values, cannot run by the clock
- A DuckDB file cannot be read while bloodtable has it open
- A run stops after two hours

macOS starts bloodtable for this every five minutes with `~/Library/LaunchAgents/io.github.k11q.bloodtable.clock.plist`. That file is only there as long as there is a schedule. If you delete the app, delete the file too.

## Command line

`bloodtable` in Terminal or in a script uses the connections of the app, so no password is in your scripts. The app does the work, and starts in the
background if it is not open. What a connection allows other apps, Safe Mode and hidden values count here too.

1. Once: `sudo ln -s /Applications/bloodtable.app/Contents/MacOS/bloodtable /usr/local/bin/bloodtable`
2. In the app, make a token under **Connect AI Apps…** in the app menu, and call it “Command line”.
3. `bloodtable pair`, and paste the token. It goes to your Keychain.

```sh
bloodtable connections
bloodtable tables -c Shop
bloodtable query -c Shop "select id, email from users" --format csv > users.csv
cat report.sql | bloodtable query -c Shop --format json
```

In Terminal you see a table, and a file or a pipe gets CSV. There are at most 10,000 rows, and if there were more, it says so beside the output. For whole
tables, export in the app. `bloodtable help` lists the options, and with what code it ends. The app asks you before a connection is used for the first time.
**Run Shell Script** in Shortcuts and `do shell script` in AppleScript can use all of this.

## AI apps (MCP)

bloodtable can let AI apps on this Mac use your connections, without giving them a password. It is off until you make a token under **Connect AI
Apps…** in the app menu, or in Settings, AI apps. The token is only shown until you press **Done**. For OpenCode, copy the command there, run it in Terminal and start OpenCode again. Other apps that speak MCP over HTTP need the address
and the header that are shown. bloodtable has to be running, and only programs on this Mac can reach it.

An app can list connections, databases, schemas and tables, look at a table, read and count its rows, and run or explain one statement at a time. What it may do is the least of these:

- Its token: **Read**, **Read and write** or **Full access**. Only full access can delete for good, and that asks you each time.
- **Other apps** in the form of the connection, under Safety: blocked, read, or read and write. It starts with read.
- You: the app asks before a connection is used, once for each or every time.
- Safe Mode, which shows you the statement before it runs.

Queries of apps run over connections of their own, so they never touch your transactions. A connection that hides values runs no SQL for apps, and its hidden
columns stay hidden. Data files and new SSH servers have to be opened in bloodtable. What apps read can go to the maker of their AI. **Activity** lists what they did, without the SQL.

## Write SQL

While you type, a list shows the tables, columns and keywords that fit. After `on` it has whole
conditions from the foreign keys, and after `=` the values of an enum.

**Format** gives each clause a line. The settings say whether keywords are in upper or lower case, how far lines go in, and whether commas are in front.
Brackets and quotes close themselves, and go around what is selected. The settings can turn that off. Right-click in the
editor for a menu with what you need most.

Brackets, `begin` and `case` with their `end`, and long comments can be folded with the arrow beside the line. Point at the dots to see
what is hidden. Folded SQL still runs, and is copied and saved, as a whole.

Half a second after you stop writing, brackets, quotes and comments without their other half are underlined, and invisible characters
too. Point at one to see what is wrong. Nothing of this stops you from running it. The menu Query > Tidy changes the case of keywords,
removes invisible characters outside of quotes, and clears the query.

The settings can also wrap long lines, mark the line with the caret, and show spaces and tabs.

A saved query can have a **keyword**. Type it and press Tab to put the query in. Parts such as `${1:name}`
are fields, and Tab goes from one to the next.

Write `:country` for a value that you want to fill in. When you run the query, a field for each name
appears below the editor. Its menu has text, a number, a date, yes or no, and NULL. The history keeps the
names and not the values.

**Explain** shows how the database would run a statement, without running it: each step, its share of the
work, and how many rows it expects. Steps with a large share are coloured, and **Look at** says what stands out, such as a table that is
read as a whole and an index that may help. SQLite tells only the steps. **Picture** shows how the steps feed each other, **Text** what the
server said itself, and **Compare** what changed since the last plan of the same statement, or one that you keep in the menu beside it.

If a statement is slow, up to three sentences above its plan say why, and a click on one selects its step. For PostgreSQL, MySQL, MariaDB and
SQLite they also name an index that may help, which you can copy or open in a tab. On PostgreSQL, **Try it…** measures the query without and
with that index in a transaction that is always undone, and compares both plans. Writes to the table wait meanwhile, so it asks first. It is
not offered on a connection marked Production, on a read-only one, or for statements that write.

**Join Tables…** in the Query menu writes a query over several tables: choose them, their columns and conditions. They are joined by their
foreign keys, and you can choose another one or another kind of join. The query opens in a tab and does not run by itself.

**Link a Folder of SQL Files…** in the File menu shows a folder in the list of queries, with all SQL files below it. They open in tabs and
are saved where they are. If the folder belongs to a Git repository, each file says whether it is new or changed, and you can commit, pull,
push, look at earlier versions and put one back, and take back changes. The first lines of a file can say what it is:

```sql
-- name: Late orders
-- description: Not sent after a week
-- keyword: late
```

Type the keyword in the editor to insert the file. Up to 1,000 files of 1 MB are read for each folder.

## Vim and Emacs keys

The editor can have the keys of Vim or Emacs: **Settings > Editor > Keys in the editor**. The mode is shown below the editor. Shortcuts
with Command are the same in every mode.

| Vim, in the editor | |
|---|---|
| Motions, operators, text objects, counts, registers, marks, macros, `.`, visual modes with lines and blocks | As in Vim |
| `ys`, `cs`, `ds`, and `S` on a selection | Put quotes or brackets around, change or remove them |
| `:w`, `:q`, `:wq` | Save, close, both, with the usual questions. `:q!` asks too |
| `:run`, `:2,5run`, `:runall` | Run, as the buttons do |
| `:s/a/b/g`, `:%s`, `:noh`, `:12` | Replace, hide what was found, go to a line |
| `gd`, `K` | Open the table under the cursor, or say its columns |
| `]d`, `[d` | Go to the next marked mistake, or the one before |

| Vim, in the rows | |
|---|---|
| `h j k l`, `gg`, `G`, `0`, `$`, `^D`, `^U`, counts | Go around |
| `v`, `V`, `y` | Select cells or rows, and copy |
| `i`, `dd`, `u` | Edit, mark for deletion, undo. Nothing is written before you save |
| `/`, `n`, `N` | Find |

**Mappings…** in the settings takes the `map` lines and the leader of a `.vimrc`. Nothing in the file is executed, and lines that were
left out are listed. The commands of Vim that run programs or read files do not exist here.

With Emacs keys, Option is Meta. There are the motions, the kill ring, the mark, `C-t`, `C-s` and `C-r`, and `C-x C-s` saves. Control-Space and
Control-G belong to Emacs then, and suggestions come with Option-Escape. Characters that need Option cannot be typed in the editor.

## Sort and filter

Click on the name of a column to sort by it, again to turn the order around, and a third time to stop.
Hold Option to sort by several columns.

**Filter** shows only some rows of the whole table, not just of the page you see. For a column with JSON, a condition
can be about a field inside it, such as `address.city`. Each filter is a line: press **Apply** to use only that one, or **Apply All**
for all that are ticked. What the rows follow is green and says **Applied**. Press **SQL** to write what comes after `where`. Like other SQL, a written filter follows the rules of
Safe Mode, and suggests columns and words while you type: Tab takes one. **View > Use the Filter** turns it off and keeps it for later.

With two or more, the arrow beside **Apply All** chooses whether all or any must be true. **⌘F** shows the filters, **⌘I** adds one, **⇧⌘I** removes it, **⌘B** ticks it,
**⌘↑** and **⌘↓** go to the next, and **⌘↩** applies all. Right-click a line to duplicate or move it. The menu at the left saves a filter under a name, for every table of the connection that has its columns. **Not applied** means that the rows do not follow the bar yet, and
Escape first takes such changes back.

**⇧⌘F** finds text in the loaded rows of a table. In the SQL and in the result of a query, **⌘F** does. Its menu looks for whole words, for a regular expression or in one column only. **⌥⌘F** also replaces:
the new text is taken as it is, and nothing is saved until you save. **Search all rows** asks the database, in place of the filter.

**Colour…** in the menu of a cell colours all rows, or only the cells, with the same value. **Colour rules…** there lists the rules of the
table, for other comparisons too. The first rule that fits decides. Those for the result of a query are not saved.

Right-click a cell to copy it, to filter by its value, or to follow its foreign key. An arrow in a cell with a foreign
key also opens the row that it means. Right-click the name of a column to sort, freeze or hide it, or to choose among
its values. bloodtable remembers this for each table of a saved connection.

Click the name of a column in a query result to sort the rows that are here. **Choose columns** in the menu of a header
hides several at once, and **⇧⌘J** goes to a column by its name.
**Filter by value** in that menu narrows a query result to some values, without running the query again. **Clear value filter** takes that back, and
**Add a condition…** begins one on that column in the filter of a table.

Drag the name of a column to move it: a line shows where it lands. **Move left**, **Move right** and **Reset the order of
columns** in its menu do the same. The order is remembered for each table, and copies and exports of its rows use it. An export of
a whole query, or of a whole collection or index, keeps its own order. What a save writes does not change.

**Wrap long text**, in the same menu and under View, shows 2, 3 or 5 lines of each value in higher rows, for all tables. Text
that is there but empty shows as **Empty**. Right-click the space below the rows to add one, import, export or reload.

At the bottom is how many rows there are. For large tables this is what the server estimates; click on it to
count them all, which can take long and can be stopped. SQLite has no estimate, so there it says "more than
100,000", or another number from the settings. For Redis, only the first 50,000 keys are counted. Select several cells to see their sum and average, and click on one of these figures to copy it.

## Follow rows

If a cell has a foreign key, its arrow opens the row that it means in the same tab, and Back returns. Right-click the
cell to open it in a new tab. **Space** shows the row without leaving. **Return** lists the rows of the other table to
choose one: search them, and pick the column that is shown beside the key.

The panel with the whole row shows each value in full, with JSON laid out, and changes one column of all selected rows
at once. The arrow in a value has what fits its type: a calendar, now, NULL, the default, or the values of an enum. **Linked rows** lists the rows that
this one belongs to, and the tables with rows that belong to it. The menu beside the search copies the row, and shows it as JSON, a tree to search and
to copy parts from, where the arrow of a foreign key opens the row that it means right there, only what is changed, or facts about the table, such as its size.

## Change values

Dates open a calendar, and values of an enum or a set a list. A column for JSON only takes valid JSON; in
other columns, text that was JSON and is not any more is kept only with **Keep as text**. In a text of
several lines, Return adds a line and Command-Return keeps the text. Right-click a cell to set NULL, the default, the
time now or a new UUID, random or by time (v7). **Custom…** below the values of an enum takes any other text.

**Restore Previous Values…** in the Data menu, and in the menu below the rows, puts back what the last save of a table replaced, also deleted rows. It shows
all of it first, and changes nothing if one of the rows was changed since. The app forgets it when the connection is closed.

## Look at whole values

**⌥↩** shows the selected value above the rows. Invisible characters in it, such as a no-break space, have a red line below them. Binary values are shown as hex with their text beside it, up to 16 MB; if one is
longer, the bar says so. PNG, JPEG, GIF, WebP and BMP are shown as pictures, up to 32 megapixels; an animation shows only its first
picture. An SVG is drawn by macOS (**Linux** says what is different there), which loads nothing that it links to; one that takes longer than two seconds stays text. TIFF, HEIC
and AVIF are recognised, but only shown as hex. A picture can be copied. **Edit** changes bytes as hex. Save a value to a file, or load a file of up to 256 KB into the cell; it
is saved like every other change. ClickHouse, MongoDB, Elasticsearch and Redis cannot take files.

JSON is shown as a tree. Return or a click on an arrow opens and closes a part, the search leaves only what fits and where it is, and
a right click copies a value, all of the JSON, a name or its path, such as `$.user.emails[0]`. JSON of more than 100,000 parts or 100 levels
stays text. **⌥↩** again, or **Edit**, changes the text. Values of query results can be read there too, but not changed.

A list has a row for each element: arrays of PostgreSQL, ClickHouse and DuckDB, vectors of pgvector, and JSON arrays. Lists and
objects in a JSON array are changed as text, and **Tree** shows what is in them.
Return changes an element, Delete removes it, and the buttons add one, move it or set it to NULL. A vector shows its dimensions and
takes no other number of them.

A web address in a value is opened or copied from the menu of its cell.

Serialized PHP, MessagePack and Avro files are recognised and shown as a tree too. Protobuf is not, because nothing marks it: choose it with
**Show as…**, and its fields have their numbers. **Protobuf with a schema…** takes the text of a `.proto` file, and then they have their names.
**Avro with a schema…** takes an `.avsc` file, for values that have no schema in them. A number of a schema registry before the value is skipped,
but no registry is asked. Files that a `.proto` file imports are not read. Snappy and other packings of Avro are not read.

**Show as…** in the menu of a column name shows its values in another form: text, JSON, hex, PHP, MessagePack, Protobuf, Avro, a UUID (also one that MySQL's
`uuid_to_bin(…, 1)` swapped), or Unix time in seconds or milliseconds as the time where you are, with its distance from UTC. Such
values are blue, and the name says how they are shown. Only what you see changes: editing, copying, finding, filters and
exports use the stored value. bloodtable remembers this for each table.

## Charts

**⌥⌘4**, or the symbol at the bottom right, draws the loaded rows as bars, a line, an area or points. Choose the columns for across and up,
and one that splits the rows into series. The pointer or the arrow keys show the values of a point. Rows of the same category are
added up. At most 2,000 points and 20 series are drawn; the bar at the bottom says what was left out. Dates have the same distance
from each other, in the order of the rows.

## Maps

If a column of the loaded rows has points, lines or areas, **⌥⌘5** or **Map** beside **Chart** shows them on a map. It reads PostGIS, the points and polygons of
PostgreSQL itself, MySQL, MariaDB, ClickHouse, GeoJSON, `geo_point` of Elasticsearch, and WKT or WKB from anywhere. Two columns with latitude and longitude work too, such as `lat` and
`lng`, or `pickup_latitude` and `pickup_longitude`. If there are several, **Places** chooses.

Drag or scroll to move the map, and hold ⌘ while you scroll to zoom. Click a shape to select its row, and double-click it to go to that row in the table. The
arrow keys go from row to row. The bar at the bottom says how many rows are not on the map, and why. Values up to 32,000 bytes are loaded whole for this, but
only 1,000 bytes of a text in SQLite and DuckDB. A hidden column has no map until you reveal the whole column.

The land is part of the app, so a map asks no server, and nobody learns what you look at. It is coarse: it has no streets, borders or names. Coordinates in
degrees (such as WGS 84) and Web Mercator are on that map. All others are drawn flat, without land. Curves are not drawn. The panel at the right (⌥⌘I) has a small map of each shape in the row.

## Change tables

**Structure** shows the columns, indexes, foreign keys, checks and triggers of a table, each behind a tab.
**Definition** shows the SQL that makes the table. Change all of it like rows: double-click a cell or type into it, press **Add** or **Remove** at the bottom, and save. Types,
tables, columns and what happens on delete are offered in a list, which gets shorter while you type, and anything else can
be typed too. Yes and no turn around at once. Under **More** are the parts of a column that have no place of their own.

Right-click a part, or press **⋯** below the list, to duplicate it, to copy it as SQL and paste it into another table, or
to go to the table of a foreign key. In MySQL, MariaDB, TiDB and SQLite, drag a column by its number to another place. New columns
can be dragged everywhere. Select several cells to give them one value: type it, or paste it. The panel at the right (⌥⌘I) shows and
changes all fields of the selected parts at once. The lists can be
filtered by text or by the values of a column, sorted by a click on a header, frozen up to a column, searched with ⌘F, and copied as CSV, JSON and other text. **Privileges** has who may do what with the table,
and leads to that user. The SQL of a table can have its owner and privileges too. Indexes that are never used, or not valid, have a note. A table of MySQL and all its
columns can change to another character set. **Review** shows every change and
all SQL before anything runs, and says what gets lost. Double-click a long value there to read all of it. If something is missing, it says what, and a click goes there.
SQLite must make a table again for many changes. The review says so, and opens the SQL as a query if you want to run it yourself.

Types of PostgreSQL have a form: the values of an enum, the fields of a composite type, or the default and the checks of a
domain, each with its name and comment. The SQL is below it while you type. PostgreSQL cannot remove a value of an enum or move
one that is there, but it can rename it, and new ones can stand anywhere. Ranges are changed with a query.

**Parts** has the files that ClickHouse keeps the rows in, with their partition and size. It merges them, and drops or detaches
partitions. A detached one stays on the server until a query attaches it again.

**Table** has what is set for the whole table, such as the engine and the character set of MySQL, and what the server knows
about it, such as its size.

PostgreSQL, MySQL, MariaDB, ClickHouse and SQL Server also have comments: those of the columns are in the last column of
the list, and that of the table is above it. **Edit comment…** in the menu of a table or view changes that too, and so does the
panel (⌥⌘I), also for a function, sequence, type or trigger of PostgreSQL.

Right-click a table, or press **⋯** beside it, to rename it, remove its rows, drop it, import a file into it, or edit a view.
A new name is typed in the list: Return saves it, and Escape leaves it. The menu also copies the SQL that creates the table, and an insert statement with a name for each value, which you fill in before it runs. With several
tables selected, this is for all of them. The menu beside the filter makes a table, which starts with a number and a name for each row, a view, or
what else the database can have. The **⋯** beside it loads the list again, and hides schemas that you do not need. **Find** still looks in those.

The star beside a table makes it a favourite. Favourites are on top of the list, and each connection keeps its own. **Only recent ones** in the **⋯** above the list shows only the tables
that you opened last, and their menu removes one of those or clears them all.

The **⋯** above the list also chooses what it shows: the comments of tables, about how many rows they have, and the tables of the server itself, which cannot be changed here.
The rows are what the server last estimated, so nothing is counted. SQLite has no comments and estimates, and MongoDB, Redis and Elasticsearch have none of the three.

**All tables and sizes** there lists every table with its rows, size and comment. A click on a title sorts, typing a name goes to it, and Return opens it. It is there for PostgreSQL, MySQL, MariaDB, SQL Server, ClickHouse and DuckDB.

**Drop** and **Remove all rows** only mark a table in the list, in red or in amber, and the same command takes the mark off. Nothing happens
until you save: **Review and save…** below the list, or Command-S if the tab has no changes of its own, shows all the SQL and asks, also where changes run at once.
There PostgreSQL can take along what depends on the tables, and MySQL and MariaDB can ignore foreign keys. Marks are gone when the connection closes, so it asks first.

## Diagram

**Database > Diagram** shows the tables of a schema with lines for their foreign keys. A fork is at the end that can have many rows. For one
table and those it is linked with, right-click it and choose **Show links in a diagram**. Drag boxes to where you want them: each connection
keeps that, and a button in the bar arranges them automatically again. The bar also chooses whether a table shows its columns, only its keys, or only its name. Scroll or drag to move, and hold Command while you scroll to zoom. Click a table to
see what it is linked with, double-click it for its rows, and right-click it for its structure. Hold Shift or Command to pick several tables,
and join them in a query with the menu of a right click. **⋯** starts a new table, exports a PNG, PDF, SVG, Mermaid, Graphviz or DBML file, and says what is
shown: views, lines from table to table instead of column to column, and tables that only link two others as lines.

DBML is the text of dbdiagram.io. Such a file has all columns, whatever the diagram shows. The other way round, open a `.dbml` file or drop it on the window:
a new tab has the SQL that makes its tables in the database of this connection. Comments at the top say what is different there. Nothing runs before you run it.

The diagram changes tables too. The panel at the right shows the columns and foreign keys of the picked table, and a click opens one of them. The menu
of a right click adds and deletes them, and a drag from the dot at the edge of a column to another column makes a foreign key. Changes wait, in as many
tables as you like, until you **Save** them together. **Review** shows them and their SQL first, and ⌘Z takes them back one by one.

Redis, etcd, MongoDB, DynamoDB, Convex, Neo4j, InfluxDB, Elasticsearch, ClickHouse, Cassandra and ScyllaDB have no foreign keys, so they have no diagram.

You see all the SQL of a change first, and what would be lost with it. Dropping a column or changing its type always asks,
also where changes run at once. Afterwards:

- SQLite, DuckDB and PostgreSQL do all of it or nothing. MySQL and MariaDB cannot undo a statement that changes a
  table, so if a later one fails, the app says how many did run.
- SQLite cannot change most things in place. The app then makes a new table, copies the rows and puts it in
  place of the old one, with its indexes and triggers. Large tables take a while. New names for columns must
  be saved before such a change.
- Changes to a table never wait for a commit, and are refused while a transaction is open.

## Transactions

After a `begin`, a bar at the bottom shows that a transaction is open, with **Commit** and **Roll back**. Saving rows and
importing files then become part of it.

If you run everything in the editor and it changes something, it runs in one transaction: if a statement
fails, all of it is undone. That does not happen if the SQL has its own `begin`, or a statement that cannot
be undone, such as `vacuum`, or `create table` in MySQL and MariaDB.

With **Wait for Commit**, beside the levels of Safe Mode, your first change begins a transaction by itself.
MySQL and MariaDB do not have this, because they commit some statements on their own.

## Hidden values

**Hide values** in the options of a connection shows dots instead of the values in some columns. It is off at first, and starts with
rules for columns such as `*email*`, `*phone*`, `*iban*` and `*password*`, which you can change. A rule has a column, a table if it is for one
only, and what stays: nothing, the last 4 signs, or what follows the @ of an address. The rows, the panel beside them, the review of
changes, copies and exports all have the dots. **Reveal** in the menu of a cell or column name shows a value, its column or everything until
you close the tab. You can change a hidden value without seeing the old one. The error messages of the server are not kept in the history.

This guards against looks over your shoulder and careless copies, not against someone who writes queries: in the result of a query, a rule only knows the name that
the column has there, so `select email as x` shows it. The server's own messages can also have a value.

## Copy, export and import

Drag the number of a selected row to take all selected rows to another app, as the same text as **Copy**. Hidden values stay hidden. In
Structure this also works, where a column that can move in its list only leaves it to the side.

**Copy, export** copies the selected cells as CSV, tab-separated text, JSON, Markdown, SQL inserts, SQL
updates or a list for `in`. A single selected cell stands for its whole row.

**Export** opens a window where you choose the rows (the whole table with its filter and order, the last query, which
runs again for that, the rows on screen, or the selected ones), the format and the name of the file, and see how it will
begin. It shows how far it is, can be stopped, and shows the file in Finder at the end. The new file replaces an old one
only once it is complete.

For CSV you choose what separates the values, the quotes, what stands for NULL, the ends of lines, the names in the first
row, and the encoding: UTF-8, with a mark for Excel if you like, UTF-16 or Windows-1252. Line breaks can become spaces, and
numbers can have a decimal comma. Copies are written the same way, but always as UTF-8. Texts that
begin with `=`, `+`, `-` or `@` can run as formulas in Excel. bloodtable says when there are some, and only changes them
if you turn that on.

The other formats have choices too: JSON without spaces, without the fields that are NULL, or with all values as texts, the name of the table above
Markdown and nothing for its NULL, the word NULL in Excel, and for SQL how many rows each `insert` has and what happens to rows that exist: it fails,
skips or updates them. That last one is for PostgreSQL, MySQL, MariaDB, TiDB, SQLite, libSQL and DuckDB, and updating needs a
primary key. DuckDB also writes Parquet files if the connection may use other files, packed as you choose, and MongoDB commands with `insertMany`. **Compress**
packs a text file with gzip, and importing and restoring read such files. All of this is remembered, and **Usual options** sets it back.

**Export Description as Markdown…** and **as HTML…** in the File menu write a file for people about all tables: their
columns, types, keys, comments, and where foreign keys lead. The SQL of a table, function or trigger has buttons that save it as
a file or open it in a new tab.

In **Excel** files (.xlsx), numbers with more digits than Excel keeps are texts, and so are dates with a time zone, before
March 1900 or finer than a millisecond. SQLite does not check its types, so its dates are texts too. After 1,048,576 rows
the rest goes on in another sheet, and texts are cut after 32,767 characters. The window says so whenever that happened.

**Generate rows…** in the menu of a table adds up to 10,000 made-up rows, all or none. Names, addresses, dates and numbers fit
their columns, foreign keys take rows that are there, and you see the first rows before anything is added. Choose for each column what it gets:
something made up of another kind, such as a city, one value for all, NULL, or what the server fills in. **Open in a tab** writes all of the rows as SQL there instead of adding them.

Before a save deletes rows, the window says how many rows of other tables go along, lose their value or stand in the way, as the
foreign keys say, and **Show** opens them. This looks only at tables that refer to the rows directly. Return never confirms a save that deletes rows: click
**Save** or press Command-Return.

**Export Tables…** in the File menu, or in the menu of the tables that are selected in the list, exports several whole
tables. SQL goes into one file, all or nothing, with each table after those that its foreign keys lead to. Excel
gets one file with a sheet for each table. The other formats make a file for each table in a folder. Files that are there already are only replaced after a question, and a
table that fails does not stop the others.

**Back Up This Database…** in the File menu does the same with all tables and views, and the file also makes them again,
with keys, indexes, checks, comments and foreign keys. You choose structure, rows or both, and whether the file first
drops tables that are there. All of it is from one moment. Triggers, functions, types and users are not in the file: what
a table needs of them is named before, and at the top of the file. To bring it back, open an empty database and choose
**Restore Database…** in the File menu. It says where the file goes and which tables are there already, and only runs files of SQL. This works for PostgreSQL, MySQL, MariaDB, SQLite, libSQL and DuckDB. The others only export rows.

**Compare rows with…** in the menu of one or several tables, or **Compare rows…** after a comparison of structure, finds rows that
only one side has, and those that are different, with the cells marked. Choose the columns that name a row, which columns are compared,
a condition, and whether only the first rows of each side are read. Both sides come in the order of the key, so tables can be larger than the memory; if a key repeats or the two
sides sort it differently, the window says so and compares nothing. Up to 1,000 differences of a table are listed, and all are counted. Choose which rows to
bring over: you read the SQL first, rows that are only there stay unless you choose them, and a row that changed meanwhile stops all of it.

**Duplicate Database…** in the File menu makes a second database with everything in it: PostgreSQL copies it whole while
nobody else uses it, MySQL and MariaDB get new tables, rows, keys and views, ClickHouse tables and rows, and a SQLite file
is written to a new place. The window names what does not come along.

**Compare Structure with…** in the Database menu shows what is different between this database and another one of the same
kind: tables and views that only one has, and for the others each column, key, index, foreign key, check and comment. It
always says which of the two stays as it is and which one can change, and **Swap** turns that around. Choose what to
apply, read the SQL, and confirm it. What removes something or can cut values is marked, and not chosen at first. Before
anything runs, the database is read again, and if it is not as it was compared, nothing happens. It is all or nothing,
except in MySQL and MariaDB, which stop at the first statement that fails. **Compare also** adds triggers,
functions and types, and the order of columns, which PostgreSQL cannot change. Sequences, users and options of tables are not compared or not changed.
The list can be filtered by name and by what happens, and **Definitions** shows the SQL of both side by side. The SQL for what is chosen can be copied,
saved as a file or opened in a tab. **Save this comparison** puts it into the list of **Compare Structure with…** for both of its connections. This works for PostgreSQL, MySQL, MariaDB, SQLite,
libSQL and Cloudflare D1.

**Copy to a connection…** in the menu of one or several tables, or of selected rows, writes them to another connection, also
of another kind. Choose the name and schema there. A new table gets fitting types, its key, its simple indexes and the foreign
keys between the tables that go along, and the window names what cannot be the same. For a table that is there, choose where each
column goes, by name, by position or as the last time, whether a row with the same key stops the copy, stays or is replaced, and
whether the rows that are there are deleted first. Give each table a condition or a number of rows, or copy only the structure. You read the SQL before anything runs.
Rows go over in parts, so tables can be larger than the memory. It is all or nothing, except that new tables stay in MySQL,
and also the rows so far in ClickHouse, and the window says so. It works between all databases with SQL. To copy to another
database of the same server, open that database first.

**Import** first reads the whole CSV, TSV, Excel or JSON file and shows its columns with their first values. Choose where each
one goes in the open table or in another one, or skip it. They can also all go by name, by position or as the last time. Without an open table, the rows go to a new one: its types are guessed from
all values, where any doubt gives text, and you can change names, types and the key before it is made. Rows that are there already are
found by the primary key or another unique index, and can be updated or left alone. Documents are found by their `_id`. If you want that,
rows that the server refuses are left out. The report at the end counts the rows and names the refused ones, and can be saved. Lines that cannot be read, columns that go to the same place, words where numbers
belong and missing keys are named before anything is written. What separates the
values and the encoding are guessed, and you can change them, choose the sheet of an Excel file, type the text that stands for NULL, or say that the first row
has no names. Of formulas only the results are imported. It also runs files of SQL, and shows how they begin and whether they drop something. If anything goes wrong, nothing is kept,
except where the file has its own `begin` and `commit`, where MySQL and MariaDB change a table, or in ClickHouse, which
cannot undo anything. Documents stay in Elasticsearch, and in MongoDB with more than 10,000 of them, without a replica set, or when
refused ones are left out. ClickHouse can only add rows, and there and in DuckDB no refused row can be left out.

Files can also be dropped on the window. One that is dropped on an open import or restore takes the place of its file, or joins a list of
several. Otherwise SQL opens in a tab, a file with rows is imported into the shown table, and a database opens the form for a new
connection. Without an open database, a file with rows opens in a tab of its own.

## CSV, Excel and JSON files

**Open File…** also opens CSV, TSV, JSON, JSON Lines and Excel files, packed with gzip or not, in a tab of their own, without a server.
Rows can be sorted, filtered, searched, changed, added and deleted as in a table. A click on the name of a column, or **Data > File with Rows**, adds,
renames, splits, merges and removes columns, treats their values as numbers, text or yes and no, and changes all cells at once: set, replace,
trim, change the case, or fill empty ones from above. That goes for the rows that the filter shows. **Undo** takes back the last ten of these steps.
**Figures** shows sums, extremes and the most common values, **Remove Repeated Rows** keeps the first of each, and
**Import into a Table** gives the rows to an open connection.

Nothing reaches the file before you save. **Save** keeps its separator, encoding, quotes and ends of lines, and asks first if another app
changed it. Texts stay as they are, so `007` keeps its zeros. Excel and packed files can only be saved as another file. Until then the app works
with a copy in `~/Library/Application Support/bloodtable/files`, which it deletes a week after the last change to it.

## Themes

**Icon in the Dock** in Settings, Appearance, puts the icon on white or black while the app is open. Only the usual one follows the icon
style of macOS.

**Keys of…** in Settings, Keys, gives the commands keys like those of TablePlus, as far as they are free here, or the usual ones again. Keys
that you changed yourself are replaced, which is asked first.

**Themes…** in Settings, Appearance, gives the app other colours, one theme for light and one for dark. Catppuccin, GitHub, Gruvbox, One,
Solarized, Tokyo Night, Dracula and Nord are ready to use. The **+** above the list copies the theme that you see, or imports a file of this app or of VS Code. Click on a colour to write another one, like `#0b1e2d`. Each change is saved at once, and the arrow takes back all since you opened it.
A theme is a small file in `~/Library/Application Support/bloodtable/themes`, which you can also change with another app. What it does not
name stays as it is in the app.

## Several servers

| | Paste an address such as | What the app does |
| --- | --- | --- |
| MongoDB replica set | `mongodb://db-1,db-2:27018/shop` | Finds the primary. It reads from a copy only if the options say so, with `readPreference` |
| MongoDB by DNS name, such as Atlas | `mongodb+srv://me@cluster0.example.mongodb.net/shop` | Asks the DNS for the servers and options. Always encrypted, unless you choose **Encryption: Off** |
| Redis and Valkey Sentinel | `redis-sentinel://host-1,host-2/0?sentinelMasterId=mymaster` | Asks the sentinels for the primary, and checks that it is one. The sentinels can have a password of their own |
| Redis and Valkey Cluster | `redis-cluster://host-1:7000,host-2:7000` | Finds all masters, lists the keys of all of them, and sends each command to the server that has its key |

`rediss-sentinel` and `rediss-cluster` stand for the same with encryption. When another server becomes the primary, the app connects again and
finds it. A command that may have run is not sent again, so look before you repeat a change.

All of them work directly, and through SSH and SOCKS proxies, which then lead to every server. They do not work through a socket, a command or
an SSH server that leads to a socket, because there is only one server at the end of those. Also:

- The names behind `mongodb+srv://` are looked up on this Mac, also with SSH or a proxy.
- Redis and Valkey can only be encrypted without SSH and without a proxy.
- An encrypted server needs a name, because its certificate is checked against that. If a cluster or a sentinel tells IP addresses, set
  `cluster-preferred-endpoint-type hostname` or `sentinel announce-hostnames yes` there.
- In a cluster, a command with keys in different slots is refused, and so are `keys`, `scan`, `dbsize`, `flushall` and others that only
  know one server. Sessions and numbers of the server are there when you connect to one server alone.
- `redis-cli` cannot be opened for Sentinel, and neither it nor `mongosh` for a cluster or a DNS name through SSH.

## Limits

- Tables show up to 10,000 rows at a time, and queries their first 10,000, or up to 100,000 as you choose in the settings. Without
  the limit it is a million.
- Values over 1,000 bytes are cut until you open them. Those over 1 MB cannot be edited, and binary values only be replaced by a file.
- Functions, procedures and triggers are changed as SQL. SQLite has only triggers, and the other databases besides PostgreSQL, MySQL and
  MariaDB have none of this here. PostgreSQL cannot change what is under **More**.
- Binary values survive an export and import only as SQL. CSV has them as `0x…`, and JSON as Base64.
- An imported file is read into memory as a whole. Files with commands for `psql` are refused: use
  `pg_dump --inserts`.
- Only tables with a primary key can be edited in the grid, except in DuckDB and ClickHouse. A save is refused if someone else has
  changed the same cells since they were loaded.
- Upper and lower case: **contains** and the ones like it ignore it, and **equals** does not, except where
  MySQL, MariaDB or SQLite decide otherwise.
- SSH: key files can be Ed25519, ECDSA with P-256 or RSA, and have a passphrase; add other kinds of keys to the agent.
  Of `~/.ssh/config`, `Match` and `ProxyCommand` are not followed.
- PostgreSQL: IPv4 only, and no MD5 passwords.
- MySQL and MariaDB: a query with its own large `limit` is still sent in full by the server.
- MySQL, MariaDB and TiDB: a read-only connection also refuses statements that only look like a change, such as `set @a = 1`.
- Redis and Valkey: the keys of a database are the rows of a table, and names with a start in common, such as `user:1`
  and `user:2`, get a table of their own. Names, times and strings can be changed there, and everything else with
  commands, one on each line. Up to 50,000 keys of a table are read, and 100 entries of a value until **Load all**.
  If the server refuses one of the commands of a save while it runs them, the others stay.
  Not there yet: files, `subscribe` and `multi`. In a cluster, keys in different slots cannot be changed together.
- ClickHouse: use the port for HTTP, 8123, or 8443 if it is encrypted. Its keys can repeat, so a row is only changed if
  exactly one has all of the loaded values. Values that ClickHouse would turn into others, such as 300 in a `UInt8`, are
  refused, also in files. Nothing can be undone: if a save or a file fails in the middle, what came before stays, and the app says so.
  A change that someone else makes in the moment between the check and the save is not noticed. Columns of the sorting
  key, and lists, are changed with a query, and so are tables. Bytes that are not text cannot be exported; use `hex`.
- Trino: the connection has a user, a catalog and a schema to begin with, such as `hive/web`. Without a catalog you choose one from the
  list. The port is the one for HTTP, 8080. A password is only ever sent over TLS, also to this Mac, and never to another server than that of
  the connection: behind a proxy, Trino needs `http-server.process-forwarded=true` to give its own address. Tables and views can be listed,
  sorted, filtered, counted and exported, and everything else is SQL. Pages after the first need a sorted column, because without
  one Trino gives the rows in any order. Rows that differ only in a list, a map or JSON can then still change places.
  Rows and tables cannot be changed here without writing a statement: Trino has no keys, and each catalog can do something else. There is
  also no import, no backup, no export as SQL, no search in all tables and no list of activity. **Stop** ends the statement on the server. A statement is
  never sent twice, also if the connection breaks, and the app then says that it is not known what happened. `use` and `set session` stay until
  you disconnect; transactions, `prepare`, `set role`, `set path` and `set session authorization` are refused. Log in with a name, or with a name and a password: there is
  no Kerberos, OAuth or JWT, and no certificate of your own. Bytes inside a list or a row are shown as `0x…`. Answers over 32 MB for one page are refused.
- Cassandra and ScyllaDB: the port is the one for CQL, 9042, and a keyspace is optional. The app talks only to the server that you name, and with TLS to every
  other computer unless you choose **Encryption: Off**. Keyspaces, tables, views and types are listed, and rows can be filtered, changed and exported as CSV, JSON and so on.
  - Filters have only the comparisons of CQL: no "contains", no NULL, no "or". If a filter or a count has to read the whole table on all servers, the app says so and asks
    first. Pages follow one after the other, without a last page or a jump to a later number, and rows cannot be sorted: CQL only sorts inside one partition.
  - A change names the row by its whole primary key and has the condition that its values are as they were loaded. A new row is refused if its key is there
    already. Each change is on its own: if one fails, those before it stay, and the app says how many. Such a condition costs the servers more than a plain
    write. Programs that write without conditions at the same moment can still win. If a row has nothing but NULL beside its key, the app cannot tell
    it from a deleted one. Static columns, counters, the key itself and values of which only the start is loaded are not changed here.
  - A statement is never sent twice, also after a timeout or if the connection breaks, and the app then says that it is not known whether it ran.
    The protocol cannot stop a statement, so **Stop** and the time limit close the connection, and the server may still finish it. `use` comes along to the next connection.
  - There is no import, backup, export as SQL, plan, list of activity, search in all tables, or form for tables, views and types: write a statement. Log in with a user
    and a password or without; there are no certificates of your own. Statements read and write with the consistency `LOCAL_QUORUM`, and that cannot be changed.
- DynamoDB: **it was only tested with DynamoDB Local 3.3.2, which is a program of AWS, and never with an account at AWS.** For AWS, leave the address empty and enter
  a region with an access key, or the name of a profile of the AWS CLI, whose keys are looked up each time you connect. For DynamoDB Local, enter its address; the region and
  the keys are optional then. The secret key never leaves this Mac, because each request only has a signature that is made with it. To anything but this Mac the app only connects with TLS.
  - Tables and their indexes are listed, and items are rows with a column for each attribute that one of them has. For tables after the first 200, keys and indexes are not
    asked for, so their items can only be read. Opening a table reads one page. Filters are PartiQL, and if one does not say which value the partition key has, DynamoDB reads
    the whole table and AWS charges for that. So the app says so and asks first, and also before it counts or exports all items. The number beside a table is from AWS, and up to six hours old.
  - Pages follow one after the other, without a last page. Items are only sorted by the sort key, and only among those with one partition key. There is no "ends with", pattern or list of the values of an attribute.
  - Values keep their type and all of their digits. Sets and bytes inside others are shown with their type, such as `{"SS": ["a"]}`. A missing attribute is not NULL. To give an attribute
    another type, edit the item as JSON.
  - A save changes up to 100 items, all of them or none, and only if what it changes is as it was loaded. A deleted item has to be the same as a whole, and a new one never replaces another.
    The key of an item and the items of an index cannot be changed.
  - Something that changes items is never sent twice, also if DynamoDB is busy or the connection breaks, and the app then says if it is not known whether it ran. What only reads is asked for up to six times.
  - Tables and indexes are made and changed in the console of AWS or with its CLI. There is no import, backup, export as SQL, transaction that stays open, plan, list of activity or search in all
    tables. What reads a whole table does not run by itself on a board or again every few seconds, and nothing runs by the clock. Keys with a session token only work through a profile.
- etcd: **tested with etcd 3.4.45 and 3.7.5 in Docker, each with one member, and not with a cluster of several or with Kubernetes.** It needs etcd 3.4 or later. Addresses such as
  `etcd://host` and `https://host:2379` can be pasted, and the port is 2379. The app speaks to the JSON gateway of etcd, which is on unless someone turned it off.
  - You log in with a user and a password, or without. Keys and passwords only go over the network with TLS, except to this Mac or through SSH. **There are no certificates of your own, so a
    server that asks for one, such as that of most Kubernetes clusters, cannot be reached.** A connection has one address, and does not go to another member by itself.
  - The list has all keys and their prefixes up to a slash, which the app finds without reading every key. If there are very many, it says that some are missing. A user who may
    only read a part sees the prefixes of its roles.
  - Keys are rows with their value, version, revisions, lease and the seconds that are left of it. The next page shows the keys as they were when the first was loaded. If the server has
    compacted that revision since, the app says so, and you load the keys again. For more than 100 leases on a page, the time is asked for when you open the cell.
  - Filters are only for the key: how it starts, and what comes before or after it. There is no other sorting and no search in values, because etcd would have to read every key.
  - A value is shown as text, JSON or hex. A key that is no text is shown too, but only commands can change it, such as `put "\xff" a`. A key cannot be renamed.
  - A save changes all keys or none, and only if nobody changed one of them since it was loaded. A value keeps its lease. etcd takes up to 128 changes at once, if it is not set up for more.
  - **Only the app makes a connection read-only**, because etcd has no setting for that. A user whose role only reads is safer.
  - The editor takes these commands of `etcdctl`: `get`, `put`, `del`, `lease grant`, `lease revoke`, `lease timetolive`, `lease list`, `member list` and `endpoint status`. Others are refused, such as those that
    change members, users or roles, compact, defragment, take snapshots or watch. Safe Mode asks before those that write, and always before `lease revoke` and a `del` of several keys.
    A `put` of your own replaces what is there and its lease, as `etcdctl` does.
  - What changes keys is never sent twice, and if the connection breaks, the app says that it is not known whether it ran.
  - The server activity lists the members of the cluster. Only the one you are connected to says how it is, and the app does not ask the others. In etcd 3.4, only root may see that state.
  - There is no import, export, backup, diagram or search in all keys, and nothing runs by the clock.
- InfluxDB: **tested with InfluxDB 1.13.2, InfluxDB 2.10.3 and InfluxDB 3 Core 3.12.4, each in Docker, and not with InfluxDB Cloud or Enterprise.** Choose the version in the form, because each
  has a language and a login of its own. The app asks the server for its version, and says so if it is another.
  - Version 1 has a user, a password and InfluxQL. Version 2 has an organization, a token and Flux, and a text that begins like InfluxQL runs as InfluxQL. Version 3 has a token and SQL. The
    password or the token only goes over the network with TLS, except to this Mac or through SSH.
  - Measurements are listed with their tags and fields, those of another retention policy under its name. A table opens with its last 24 hours, the newest first, and the button beside the
    filter chooses another range. A condition that says where the time begins counts instead. Before the app reads the points of all times, it asks: for rows, counts, exports, your own
    queries and AI apps. Whether a query does that, the app reads from its text, and a `limit` is no beginning. Boards, repeated queries and the clock never do that.
  - Times keep their nanoseconds, and whole numbers all of their digits.
  - **Points are only read.** A point has no name but its time and its tags, so changing those would make another point. There is no editing, import, backup, export as SQL, diagram, list of
    activity, search in all tables, or form for tables. Statements such as `drop measurement` and `select … into` run, and Safe Mode asks first. A script in Flux counts as a change unless every function in
    it is known to only read. What changes something is sent once, and if the connection breaks, the app says that it is not known whether it ran.
  - InfluxQL only sorts by time, has no NULL, and cannot list the values of a column. Versions 1 and 2 count points by reading them if there are several fields, and an export there
    reads the points twice, because only the points say which columns there are. Several tables of Flux become one, with all of their columns.
  - In version 3, two columns of a query cannot have the same name: give one another name with `as`. Version 3 cannot be changed with SQL at all.
- Oracle: **tested with Oracle Database 23.26.4 Free in Docker, without TLS, and with no other version.** It speaks the protocol of 12.1 and later. The port is 1521. Enter the service as the
  database, such as `FREEPDB1`, or write `sid=NAME` into the options. Addresses such as `jdbc:oracle:thin:@//host:1521/service` can be pasted, but names of `tnsnames.ora` cannot.
  - **With TLS, only version 1.3 works, which Oracle has since 23ai.** Reach older servers through SSH, or on a network that you trust with **Encryption: Off**. There are no wallets, so an
    Autonomous Database has to allow TLS without one. Oracle's own network encryption is not there, and a server that demands it is refused. You log in with a user and a password, and not as SYSDBA.
  - Tables, views, materialized views, functions, procedures, packages, sequences and types are listed by schema, without the schemas of Oracle itself. The structure of a table and the text of a program are
    only shown. Open the text in a new tab to change it. Where the server does not let you see a definition, the reason is there instead.
  - **An empty text is NULL there**, so an empty cell is saved as NULL, and the app says so. Only a CLOB can be there and be empty.
  - **`create`, `alter`, `drop`, `truncate`, `grant` and the like save everything that was done before them**, also if they fail. With an open transaction the app asks first. Otherwise each statement is kept at once.
    To begin a transaction, run `savepoint a` or `set transaction`, which Oracle has instead of `begin`.
  - A program from `begin` or `declare` to its `end;` is one statement. A line with only `/` ends it. What `dbms_output` writes is not shown.
  - A change names the row by its primary key and has the condition that its values are as they were loaded. Tables without a primary key are not edited here. Up to 2000 bytes of a RAW or BLOB can be saved. LONG,
    VECTOR, XMLTYPE, objects and BFILE cannot be changed, and the last three are not shown: use `xmlserialize` and the like. In a database whose character set is not Unicode, a save refuses letters that it does not have.
  - BOOLEAN is shown as 1 and 0. A time with the name of a zone, such as Europe/Berlin, is shown in UTC and not changed.
  - A statement is never sent twice. **Stop** ends it on the server. If the server does not confirm that within seconds, as while it sleeps, the connection is closed.
  - There is no import, backup, export as SQL, copying to another connection, search in all tables, list of activity or form for tables, and nothing runs by the clock. The first connection after the server started can take
    a few seconds longer.
- Neo4j: **tested with Neo4j 2026.11.0 Community in Docker, and not with Aura, a cluster or the Enterprise edition.** It needs Neo4j 5 or later. Addresses such as `neo4j://host`, `bolt://host`
  and `neo4j+s://host` can be pasted, and the port is 7687. Queries are written in Cypher.
  - **With TLS, only version 1.3 works**, and the encryption of a Neo4j of your own is off until someone sets it up. SSH is another safe way. The password only goes over the network with TLS, except to
    this Mac or through SSH. For `neo4j+ssc://` and `bolt+ssc://`, name the file with the certificate: this app trusts nobody without one.
  - Labels and types of relationships are listed, and each opens as rows with a column for each property that one of them has. A relationship also shows the nodes at both of its ends.
    `elementId(n)` is the id that Neo4j gives, which can change when a node is deleted and made again. Pages, sorting, filters, counts and the values of a property work. In a condition of your own the node
    or relationship is called `n`, such as `n.age > 10`.
  - A typed value finds every type that it can be: `42` finds the number and the text, and `2020-01-31` the date and the text. Lists, points and nodes need a condition of your own.
  - Numbers keep all of their digits, and times their nanoseconds. A time with the name of a zone, such as Europe/Paris, is shown in UTC with that name.
  - **Nodes and relationships are not edited here.** Write Cypher to change them. Safe Mode asks first, and a connection that only reads refuses it, as does the server. What is not known to only read
    counts as a change, such as procedures of plugins and `load csv`.
  - Each statement is saved at once, and never sent twice. **Stop** ends it on the server and takes back what it did. `call { … } in transactions` saves in parts, so after Stop or an error the parts
    that were saved stay, and the app says so.
  - The structure of a label has its properties with their types, its indexes and its constraints, and is only shown. Neo4j reads nodes to find the properties.
  - There is no picture of the graph, import, backup, export as SQL, diagram, list of activity, search in all labels or transaction that stays open, and `$name` is not asked for. An export of a label
    reads it twice, because only the nodes say which columns there are. A cluster is reached through the one server in the address.
- SQL Server: with TLS, only the strict encryption of SQL Server 2022 and later works. Reach older ones through SSH, or on a network
  that you trust with **Encryption: Off**. You log in with a user and password, or with Microsoft Entra, but not with Windows. A save refuses
  letters that a `varchar` column does not have, but in an imported file the server turns them into others, such as `?`.
  What `print` writes is not shown.
- MongoDB: a collection has a column for each field of the documents on the page. **No field** is something else than NULL, but a
  filter for NULL finds both. A typed value finds every type that it can be: `42` finds the number and the text. Queries are written
  as in `mongosh`, but there is no JavaScript: no variables, functions or `forEach`. A changed value keeps its type, and a text that
  does not fit that is refused. A new value gets the type of the other documents, or what it looks like, and the question before a
  save says which. `NumberDecimal("1.10")` and the like choose one. **Edit the document as JSON** can change everything but `_id`. A
  save writes nothing if someone else changed the same fields, or anything in a document that is deleted or edited as JSON. Several
  changes need a replica set to be saved all or none; the app says so if the server is none. JSON files keep all types (Extended
  JSON), CSV files do not: an empty value is no field there. Up to 10000 documents of a file are added all or none. If the user is not in the database of the connection,
  write `authSource=admin` into the options. See [Several servers](#several-servers) for replica sets and `mongodb+srv://`.
- Elasticsearch 7.12 or later, and OpenSearch 2.4 or later. Log in with a user and password, or with an API key. Indexes, aliases and data
  streams are lists of documents. Pages, counts and exports of an index see it as it was at one moment. Requests are written as in Kibana,
  `GET /products/_search` with JSON in the lines below it, several after another; SQL runs too, if the server has it. What was found and
  what was counted become rows, and everything else is shown as JSON. **Stop** only ends requests of this app. A connection that may not
  change anything only sends requests that are known to read, so an unknown one is refused. A save sends whole documents, always shows the
  requests first, and writes nothing if someone else changed one of the documents since it was loaded. It has no transactions: if a later
  request of a save or a file fails, the earlier ones stay, and the app says how many. An import changes a document that has the same
  `_id` only if you choose that, and goes into an index, not an alias or a stream. Documents of an index that does not keep all of its `_source` can only be changed with a request.
  Answers over 32 MB are refused. Indexes are made, changed and deleted with a request. There is no list of activity or users.
- DuckDB: see below.
- CockroachDB: tables are changed with a query, and not under **Structure**. TiDB: plans are shown as TiDB writes them.
- libSQL and Turso: type the host and the token, or paste an address such as `libsql://shop-me.turso.io`. `http://` means **Encryption:
  Off**. Without TLS, a token is only sent to this Mac or through SSH, a socket or a command. A server lets go of a transaction when
  another program has waited five seconds to write; the app then says so, and nothing of the transaction is saved. **Stop** ends a
  statement by hanging up. If the server then does not answer, the app says that it cannot tell, and connects again. After a few seconds without use
  the server forgets settings that you made with `pragma`, except those under **Run after connecting**. `attach`, `vacuum` and
  temporary tables do not exist there. A table cannot be built again while a view uses it, or while any view is broken: drop the view first.
- Convex: **tested with a self-hosted Convex on this Mac (release `precompiled-2026-12-30-498db5e`), and never with an account at Convex.** Enter the URL of the deployment and a
  deploy key, or paste `convex://:KEY@happy-animal-123.convex.cloud`, where the signs `|`, `:` and `=` of the key are written as `%7C`, `%3A` and `%3D`. The key is in the dashboard, under
  **Settings** of the deployment. For your own server, `./generate_admin_key.sh` makes one, and the address is such as `http://localhost:3210`. **A deploy key can do everything in
  the deployment.** It is kept in the Keychain, and only sent over TLS 1.3, to this Mac, or through SSH.
  - **Documents are only read.** Convex changes them only with the functions of a deployment. The way in that this app uses refuses mutations, and the import of Convex cannot check
    whether somebody else changed a document meanwhile. This app never adds or changes functions.
  - **It uses two things that Convex does not document**: the request behind `npx convex run --inline-query`, and the list of tables behind `npx convex data`. Convex may change them.
    The app then says that it does not know the answer, and shows no rows. Each answer is checked for that, because the server does not tell its version.
  - Opening a table reads one page, and one page only leads to the next. Each page is as the table is at that moment. Sorting is by `_creationTime` only. Filters compare whole values, and `30` finds the number, the whole number of 64 bits and the text;
    `30n` is only the second. Greater and less compare numbers with numbers and texts with texts. There is no "contains". A filter other than by `_id`, counting and exporting can read
    the whole table, which counts towards the limits of the deployment, so the app asks first.
  - The editor takes JavaScript with `ctx`: an expression such as `await ctx.db.query("users").withIndex("by_age").take(20)`, or several lines with a `return`. All of the text is one
    query. One that is only `await ctx.db.query(…)….collect()` is read in parts, so it also works for large tables. Any other has the limits of Convex: 32,000 documents, 16 MiB and one second.
  - Whole numbers of 64 bits, `NaN`, `Infinity` and `-0` are shown exactly. In lists, objects and JSON files they are `{"$int64":"5"}` and `{"$float64":"NaN"}`, and bytes are `{"$bytes":"…"}`.
    Indexes, schemas, functions, files and scheduled functions are not listed.
- Cloudflare D1: **tested with a server on this Mac that answers as the documents of Cloudflare say, and not yet with a real account.** Enter the ID of the account and a
  token, and choose a database, or paste `d1://:TOKEN@ACCOUNT_ID/DATABASE`. The ID is in the dashboard under **Workers & Pages**, and a token with the right
  **Account, D1, Edit** is made at `dash.cloudflare.com/profile/api-tokens`. It is only sent to `api.cloudflare.com`, always encrypted.
  - Tables, views, pages, filters, sorting, structure, indexes and triggers are as for SQLite. **Only the app makes a connection read-only**; a token with D1 Read is safer.
  - Whole numbers of any size are shown and saved exactly. Only what a statement such as `insert … returning` gives back is rounded by D1 above 9007199254740991, and then it says **about**.
    Numbers with a fraction keep all of their digits too. One above 1e100 or below 1e-80 can be refused as changed when you edit it, if D1 runs a SQLite before 3.53, which does not read each of them exactly.
  - A save goes as one batch: all changes or none, and only if each row is as it was loaded. Cloudflare promises that a batch is one transaction only for its Workers, so the app
    checks it first. If it cannot see that, it only saves one row at a time and changes no structure. If Cloudflare fails after a change may have run, the app says that it does not know, and sends nothing again.
  - There are no transactions that stay open, so **Commit** and `begin` do not exist; several statements can still run in one transaction. `attach`, `vacuum`, temporary tables and
    most of `pragma` do not exist either. Foreign keys are always on, so a table that others lead to cannot be built again.
  - Files cannot be imported or copied into it: use `wrangler d1 execute` for that. A backup reads one table after the other, so changes meanwhile can be in a part of it.
  - D1 allows 30 seconds and 50 MB for one answer, 100 columns, 100 values in a statement, 50 bytes in a pattern of `like`, and Cloudflare 1200 requests in five minutes. A page takes two.
- PGlite: a running statement cannot be stopped, and only one program can be connected.
- Only TLS 1.3.
- When something took longer than 20 seconds and you are in another app, a notification says that it ended. macOS asks
  you the first time, and allows this only for the installed app, not for `build/bloodtable`.

## Secure connections

Servers that are not on this Mac must use TLS, with a certificate that your Mac trusts. The form can
change that, and so can these options at the end of an address, after a `?` and separated by `&`:

- **Certificate**, or `sslrootcert=/path/to/ca.pem`, trusts only the certificates in that file. Many
  hosted databases need this.
- **Encryption: Off**, or `sslmode=disable`, connects without TLS. Others on the network can then read
  everything.

## Ways to a server

**Network** in the form is how the app gets to the server:

- **SSH** goes through an SSH server, which then connects to the host and port in **General**. You
  log in with the keys in your agent, a key file, or a password, which is kept in your Keychain. The
  first time, the app shows the key of the SSH server and asks. It remembers those you accept in
  `~/Library/Application Support/bloodtable/known_hosts`, also trusts the ones in `~/.ssh/known_hosts`,
  and refuses a server whose key has changed.
  **SSH server** can also be a name from `~/.ssh/config`, which the form offers while you type, and which then fills in what you leave empty.
  **Through** lists the servers on the way, such as `me@first.example:2222, second.example`. You log in
  to those with keys, and accept the key of each one. `none` goes there directly, whatever
  `~/.ssh/config` says. If a server also wants a one-time code, the app asks for it. A code works once, so
  a lost connection asks for a new one, and **Stop** cannot stop a statement on such a connection.
- **Socket** uses a socket file on this Mac, such as `/tmp/.s.PGSQL.5432`.
- **Proxy** goes through a SOCKS5 proxy, such as `127.0.0.1:1080` or `me@proxy.example`. The proxy looks up the
  name of the server, so your network does not see it. The connection uses TLS, even to `localhost`, because a
  proxy does not encrypt.
- **Command** runs a command that opens a port on this Mac, such as `kubectl port-forward service/pg {port}:{remotePort}`,
  an AWS session, `cloudflared` or `cloud-sql-proxy`. The app picks a free port for `{port}`, takes `{host}` and
  `{remotePort}` from **General**, and ends the command when you disconnect. There is no shell, so `$HOME`, `*` and
  `|` are not special. Start with `NAME=value` to set a variable. Before a command runs for the first time, the app
  shows it and asks, and asks again if anything in it changes. What you accept is kept in
  `~/Library/Application Support/bloodtable/known_commands`. If the app crashes, the command can stay behind.

SSH, sockets and commands do not use TLS to the database unless **Encryption** is **Always**. So the way from the SSH server to
the database is only encrypted if you choose that.

## SQLite files on a server

Choose **SQLite**, and under **Network** choose **On a server, with SSH**. Then type where the file is, such as
`~/app/data.db`, because the app cannot list the files there.

- **Work on the server** runs your statements there, on the real file. The server needs Python 3.6 or later, and its
  own SQLite runs them, which can be older than the one of your Mac. Nothing is installed or left there.
- **Read a copy** copies the file to this Mac each time you connect, and removes the copy when you leave. It cannot
  be changed. If the server has `sqlite3`, the copy is a proper snapshot. Without it, a file that another program is
  using is refused if SQLite keeps a log beside it. Otherwise do not copy while something writes to the file.

Encrypted files are not supported yet.

## DuckDB files

DuckDB is not part of this app. The first time you need it, the app offers to download DuckDB 2.0.1 from github.com, 19 MB, and
does nothing until you press **Install**. Without internet, **Choose a file…** takes the same archive from another computer. It
is kept in `~/Library/Application Support/bloodtable`, and is only loaded if it is exactly the file that this app was made for.

- Files that end in `.duckdb` or `.ddb` open as DuckDB. For another ending, make a connection and choose **DuckDB** there.
- **Open read-only** changes nothing, and lets other programs read the file at the same time. Otherwise only one program can
  have it open, and the app says which one does.
- **Allow file access** lets SQL read and write other files, such as `from 'sales.parquet'`, and use the internet. It is off,
  because views in a file can do that too, and turns off when you choose another file. Extensions are never loaded by themselves.
- A file can replace functions of DuckDB with its own. If it does that with one that the app needs to find the right rows, it is
  not opened.
- A table without a primary key can be edited too: a row is only changed if exactly one has all of the loaded values.
- DuckDB cannot undo only a part of a transaction. If a statement, a save or an import fails while your own transaction is open,
  everything since the last commit is undone.
- Tables are changed with a query, and not under **Structure**. Some statements take a while to stop.
- A file with `?` in its name opens only read-only. If a schema has the same name as the file, rename the file.
- Not there yet: Parquet, CSV and JSON files as tables, attached databases, and encrypted files.

## Code

[`ARCHITECTURE.md`](ARCHITECTURE.md) says how the parts work together, what the rules are, and where new code goes.

| Path | Contents |
|---|---|
| `app/shell/app.blood` | What the window shows and how it reacts, without any input or output |
| `app/settings/settings.blood`, `app/settings/draw_settings.blood` | What can be set for the whole app |
| `app/shell/notices.blood` | When to send a notification |
| `app/shell/leaving.blood`, `app/shell/draw_leaving.blood` | What closing the window would lose, and the question about it |
| `app/rows/edits.blood` | Unsaved changes, and the SQL that saves them |
| `app/rows/cells.blood`, `app/rows/review.blood` | Changing cells and rows with undo, and what a save will do |
| `app/query/versions.blood` | Earlier texts of a saved query, and one query of the history as a whole |
| `app/sidebar/tablefolders.blood`, `app/sidebar/queryfolders.blood` | Folders in the sidebar |
| `app/shell/windows.blood` | Several windows: what goes to a new one, what all of them know, and how they close |
| `app/shell/pane.blood` | A value in a window of its own |
| `app/workspace/moving.blood` | Moves a query to another connection |
| `app/rows/rewind.blood` | Puts back what the last save of a table replaced |
| `app/connections/passwords.blood` | Finds passwords that the app does not keep |
| `app/session/redis_servers.blood` | Finds the servers of Redis: one, the primary that sentinels know, or a cluster |
| `app/session/route.blood` | Goes to a server directly, or by SSH, a socket, a proxy or a command |
| `app/session/commands.blood` | Runs commands that lead to a server or print a password |
| `app/rows/look.blood`, `app/rows/lookinside.blood` | Which rows of a table to show, and the SQL for that |
| `app/transfer/actions.blood` | Copying, and the menu for that, exports and imports |
| `app/session/files.blood` | Writes exported files safely, and reads imported ones |
| `app/transfer/exporting.blood` | The window for exports |
| `app/transfer/batch.blood` | Exports several tables |
| `app/transfer/csv.blood`, `app/transfer/draw_csv.blood` | The choices for each format of a file |
| `app/transfer/dictionary.blood` | A file that describes the tables |
| `app/transfer/dump.blood`, `app/session/dump.blood` | SQL that makes tables again, and what each database tells for that |
| `app/transfer/compare.blood`, `app/session/compare.blood` | Compares the structure of two databases, and makes one like the other |
| `app/transfer/intake.blood`, `app/session/filling.blood` | The window for imports, and how rows meet those that are there |
| `app/shell/drop.blood` | Files that are dropped on the window |
| `app/shell/opened.blood` | Files and links from the Finder and other apps |
| `app/shell/update.blood`, `app/shell/updates.blood` | New versions of the app: asking, checking and replacing itself, and what the window says about it |
| `app/shell/draw_updatecard.blood` | The card that tells of a new version |
| `app/connections/keychain.blood` | Removes passwords that another version saved |
| `app/connections/credentials.blood` | The Credential Manager, which has the Keychain's place on Windows |
| `app/connections/keyring.blood` | What has the Keychain's place on Linux, and waits there until it is unlocked |
| `bin/boot` | How long the window takes to open, such as `bin/boot $PWD/build/bloodtable 20` |
| `bin/app`, `packaging` | The app bundle, the installer, the Homebrew cask and what a release says |
| `app/rows/rowleads.blood` | Rows of other tables, opened in the row as JSON |
| `app/rows/scheme.blood` | The Avro or Protobuf schema of a column |
| `app/sidebar/databases.blood` | The lists of databases and schemas, and the SQL to change them |
| `app/structure/maintain.blood` | What is done to a whole table, schema or database, from the form to the result |
| `app/session/oracle.blood`, `app/session/oracle_wire.blood` | Asks Oracle, and keeps track of its transactions, which no word begins |
| `app/rows/oraclelook.blood`, `app/rows/oracleedits.blood` | Filters and changes for Oracle, with values written as the type of the column wants them |
| `app/session/neo4j.blood`, `app/session/neo4j_wire.blood` | Asks Neo4j, and makes rows of its nodes and relationships |
| `app/rows/cypherlook.blood`, `packages/sqltext/src/cypher.blood` | Which nodes a label shows, and what Cypher does |
| `app/session/convex.blood`, `app/session/convex_wire.blood` | Asks Convex with queries that only read, and makes rows of its documents |
| `app/documents/convexlook.blood`, `packages/sqltext/src/convex.blood` | Filters and pages in the JavaScript of Convex, and what the editor knows of it |
| `app/session/d1.blood` | Asks Cloudflare D1, and sends what belongs together as one batch |
| `app/session/etcd.blood`, `app/session/etcd_wire.blood`, `app/session/etcd_run.blood` | Asks etcd for keys and members, logs in, and runs commands |
| `app/session/etcdkeys.blood`, `packages/sqltext/src/etcd.blood` | Keys as rows with filters and changes, and what each command does |
| `app/session/influx.blood`, `app/session/influx_wire.blood`, `app/session/influx_rows.blood` | Asks InfluxDB, sends each request once, and reads JSON and the CSV of Flux |
| `app/rows/influxlook.blood`, `packages/sqltext/src/influx.blood` | Which points a table shows, and what InfluxQL, Flux and SQL do |
| `app/session/server.blood` | When to use TLS, and which certificates to trust |
| `app/workspace/workspace.blood` | One open connection: its tables, SQL, rows and unsaved changes |
| `app/sidebar/sidebar.blood` | The list of tables: sections, filter, selected tables, hidden schemas |
| `app/sidebar/alltables.blood` | The window with all tables |
| `app/sidebar/facts.blood` | Comments, estimated rows and sizes of tables, and the tables of the server itself |
| `app/sidebar/marks.blood` | Tables that are marked to be dropped or emptied with the next save |
| `app/structure/design.blood`, `app/structure/designmenu.blood`, `app/structure/about.blood`, `app/sidebar/menu.blood` | Changing what a table is made of, and tables as a whole |
| `app/structure/drafts.blood` | Changes columns and foreign keys in the diagram |
| `app/structure/diagram.blood`, `app/structure/picture.blood` | The diagram of the tables, and how it is exported |
| `app/rows/masking.blood` | Which values are hidden, and what the user revealed |
| `app/rows/viewer.blood` | Whole values that no cell can show: hex, pictures and JSON |
| `app/boards/chart.blood` | A chart of the loaded rows |
| `app/maps/maps.blood` | The map of the loaded rows: which columns have places, and what is selected |
| `app/ui/camera.blood` | Moving and zooming the diagram and the map |
| `app/boards/tiles.blood`, `app/boards/tilelook.blood`, `app/boards/boardfilters.blood`, `app/boards/boardfile.blood` | Boards: when tiles run, what they show, their filters and their files |
| `app/boards/shapes.blood` | Pictures as shapes, which the window paints and a file gets as SVG |
| `app/rows/elements.blood` | The elements of a list in a cell |
| `app/rows/showas.blood` | Columns that show their values in another form |
| `app/connections/library.blood`, `app/connections/duck.blood` | Downloads and checks the library of DuckDB, and the offer to do that |
| `app/session/traffic.blood` | Counts what goes through an SSH tunnel or a proxy |
| `app/session/lines.blood` | Gives each connection its own worker |
| `app/workspace/link.blood` | The steps while connecting, why it failed, and disconnecting |
| `app/ui/logos.blood` | The logos of the databases |
| `app/connections/home.blood`, `app/connections/form.blood` | The list of connections, and the form for one |
| `app/connections/sample.blood` | Makes the sample database |
| `app/connections/store.blood` | The file with the connections, and their passwords in the Keychain |
| `app/connections/arrange.blood` | Groups, tags and names in the list of connections, also for several at once |
| `app/connections/kerberos.blood`, `packages/gss/` | Logs in to PostgreSQL with a Kerberos ticket |
| `app/connections/entra.blood` | Logs in to Microsoft Entra |
| `app/connections/aws.blood`, `app/connections/cloud.blood`, `app/connections/web.blood` | Finds the databases of an AWS account, asks for that, and speaks with services on the internet |
| `app/connections/foreign.blood`, `app/connections/importing.blood` | Finds the connections of other apps, and lets you choose from them |
| `app/*/draw_*.blood` | Painting, beside what it paints |
| `app/session/` | Database work, on its own thread |
| `app/shell/commands.blood`, `app/shell/menubar.blood`, `app/shell/draw_keys.blood` | Every command with its key, for the window, the menu bar and the list of keys |
| `app/rows/pull.blood` | Selected rows that are dragged to another app |
| `app/shell/keysets.blood` | Keys like those of another app |
| `app/shell/shortcuts.blood` | Other keys that the user chose for commands |
| `app/main.blood` | Opens the windows, starts the threads, and connects both to `App` |
| `app/shell/system.blood`, `app/shell/linux_desktop.blood` | Where the files of the app are on each system, and the dialogs and notifications of Linux |
| `app/shell/wishes.blood` | Files, dialogs, the Keychain and the clipboard, when `App` wants something from them |
| `packages/masks/` | Rules that hide values, and what is shown instead |
| `packages/connections/` | What a connection is, how addresses are read, and what may be saved |
| `packages/imports/` | Reads the files of other database apps and of projects |
| `packages/dynamo/` | Reads and writes the values of DynamoDB, and says what its errors mean |
| `packages/etcd/` | The keys and commands of etcd, as its JSON gateway takes and answers them |
| `packages/aescbc/` | AES in CBC mode, for the login of Oracle and the passwords of other apps |
| `packages/sigv4/` | Signs requests to AWS |
| `packages/socks/` | Connects through a SOCKS5 proxy |
| `app/outside/` | The `bloodtable` command: its arguments, its talk with the app, and its output |
| `packages/cql/` | Speaks the protocol of Cassandra and ScyllaDB, and writes their values as text and back |
| `packages/oracle/` | Speaks the protocol of Oracle Database, and writes its values as text and back |
| `packages/dbus/` | Speaks with the session bus of Linux, and with the keyring of the desktop on it |
| `packages/host/` | The menu bar and the Dock icon of macOS, whether it is light or dark, and drags from and to other apps, with a little Objective-C. What Linux and Windows have of it is in C |
| `packages/bolt/` | Speaks Bolt, the protocol of Neo4j, and writes its values as text |
| `packages/passwordfield/` | A text field that shows dots |
| `packages/codeedit/` | The code editor widget |
| `packages/rowtext/` | Writes rows as CSV, JSON, SQL or Markdown, and reads CSV and JSON |
| `packages/sqltext/` | Splits SQL into statements, tells if one changes something, completes and formats it, and fills in values |
| `packages/structure/` | Reads what a table is made of, and writes the SQL that changes it |
| `packages/convex/` | The requests and answers of Convex, and its values as text |
| `packages/d1/` | The requests and answers of Cloudflare D1, and what it refuses, in words |
| `packages/dbml/` | Reads and writes DBML, the plan of a database as text |
| `packages/tablemap/` | Places tables, and the lines between them |
| `packages/charts/` | Turns columns into series, points and axes with round steps |
| `packages/shapes/` | Reads points, lines and areas as databases write them, and lays them out for a map. `tools/land.py` makes its outline of the land |
| `packages/textdiff/` | Compares two texts line by line |
| `packages/lists/` | Reads and writes lists as each database does |
| `packages/jsontree/` | JSON as a tree whose parts open and close |
| `packages/packed/` | Reads serialized PHP, MessagePack, Protobuf and Avro as JSON |
| `packages/picture/` | Tells what kind of picture some bytes are, and reads the common ones |
| `packages/symbols/` | Draws the symbols: those of macOS there, and elsewhere those of a font that it makes from simple drawings |
| `packages/plans/` | Reads query plans |
| `packages/queries/` | Saved queries and the history |

Five parts are separate packages that you can use in your own projects:
[datagrid](https://github.com/k11q/datagrid), [sqlite](https://github.com/k11q/sqlite), [duckdb](https://github.com/k11q/duckdb),
[mysql](https://github.com/k11q/mysql) and [sshtunnel](https://github.com/k11q/sshtunnel).

`./check.sh` runs the type checks, lint and tests that must pass before each commit. It tests
with real servers in Docker when Docker is running, and with DuckDB if `DUCKDB_LIBRARY` is the path of its library.
