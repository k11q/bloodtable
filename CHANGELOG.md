# What is new

The newest changes are first. A release has the lines below its version.

## 0.4.0

- Convex: connect with the URL of a deployment and a deploy key, go through its tables page by page, filter documents, export them, and write queries in JavaScript. Values are exact. Documents are only read, because Convex changes them only with functions of the deployment. Tested with a self-hosted server, and not yet with an account at Convex
- Cloudflare D1: connect with the ID of an account and a token, choose a database, and use it like SQLite. Whole numbers are exact, a save changes all rows or none, and a change that may have run is never sent again. Tested with a played server, and not yet with a real account
- More files to download: a `.rpm`, an AppImage and a `.tar.gz` for Linux, and a `.dmg` for the Mac. Those for Linux say when a newer version is out. The README says which one is for whom
- An early version for Windows on x86-64: an installer for one user and a `.zip`, which say when a newer version is out. Only a machine has tried it, and Windows warns about it, because it has no certificate. Passwords are saved in the Credential Manager. **Windows** in the README says how to install it and what is missing
- etcd 3.4 and later: keys by prefix and page by page at one revision, values as text, JSON or hex with their revisions and the rest of their lease, changes that are only saved if nobody else changed the key since, commands such as `get`, `put`, `del` and `lease list`, and the members of the cluster in the server activity. There are no certificates of your own yet, so most clusters of Kubernetes cannot be reached
- On Linux, Ctrl+Q quits the app also with an open connection. It went to the list of connections first
- A new connection is saved once if its login to Microsoft cannot be kept. The form stayed open, and saving again made a second one
- The app is 20% smaller, and starts as fast as before
- Numbers in SQLite files have all of their digits, such as 0.30000000000000004. With a SQLite before 3.53, as on Ubuntu 24.04, they were shown with 15, and a copy of the row got those

## 0.3.0

- An early version for Linux: a package for Ubuntu and Debian on x86-64, which says when a newer one is out. **Linux** in the README says how to install it and what does not work there
- Neo4j: labels and types of relationships as rows with filters, sorting and pages, queries in Cypher that show nodes, relationships and paths, plans, and the indexes and constraints of a label. Encrypted connections need TLS 1.3; SSH is another safe way. Nodes are only read here, and a statement of your own can change them
- On Linux, the logos, the coloured drawings and the symbols are there. An SVG in a cell is drawn if it has only shapes
- On Linux, the keys are written as words, such as Ctrl+Shift+O, and none needs the Super key or one that GNOME or KDE take. In a terminal, Control and a letter reach the program, and Ctrl+Shift+C and Ctrl+Shift+V copy and paste
- On Linux, passwords are saved in the keyring of the desktop, tried with GNOME Keyring. Without one, the app says why it asks each time
- The notes of a new version are shown without the marks around bold words

## 0.2.1

- The names of the columns are in a raised bar like the others, and stand at the right above numbers, with the arrow for sorting beside the name
- Rows look as they were designed: a faint stripe on every second one instead of lines, the row of the chosen cell is lighter, a deleted one is struck through, and NULL is in italics. Without **A stripe on every second row** in the settings, there are lines again
- Oracle: tables, views, functions, packages and sequences by schema, rows with filters and pages, SQL and programs, plans, transactions, and changes that are only made if the row is as it was loaded. The app says where an empty text becomes NULL, and asks before a statement that saves everything done before it. Encrypted connections need TLS 1.3, which Oracle has since 23ai; reach older servers through SSH
- In a small window, the buttons below the rows keep their size and place when the panel of the row opens
- CockroachDB: after a read that fails partway, the connection works again. Before, it stayed stuck in a transaction
- SQL Server: the cache hits in the server activity are never above 100%

## 0.2.0

- The diagram, boards and the server activity have their buttons in one bar at the bottom. The activity says who waits for whom
- Export and import use the whole window, with the options at the left and the file or its rows at the right. An import finds values that are no numbers before anything is added, and leaves their rows out, makes them NULL or sends them as they are
- The settings use the whole window, with their pages at the left and groups on each page. A page can be reset by itself, and the themes for light and dark are chosen there
- The search also finds commands of the menu bar, and says how many rows a table has. Command-1 to 6 choose one kind
- Dropping tables asks for the name of the table, says how many rows go and which tables lead to it, and offers a backup first. Return cancels where something would be lost

## 0.1.3

- InfluxDB 1, 2 and 3: measurements and tables with a range of time that you choose, filters, and queries in InfluxQL, Flux and SQL. The app asks before it reads the points of all times. Points are only read
- The structure of a table has its parts as tabs, with the definition as the last one, and the same bar at the bottom as rows. That bar adds, removes and filters
- The list of connections has groups, tags and favourites with their numbers at the left, and New connection, Edit and Open below it. A new connection starts with all databases at a glance, and Return in the form saves and opens
- The buttons of a query are in the same kind of bar as those of a table, and the last line says where the caret is
- Tabs are as wide as their names, so more of them fit, and each has its button to close

## 0.1.2

- DynamoDB: tables and their indexes, items with filters and pages, PartiQL, and changes that are only made if the item is as it was loaded. The app asks before it reads a whole table. Log in with keys or a profile of AWS, or use DynamoDB Local
- The settings open without a pause the first time
- A new look: the window is one surface of graphite, buttons are raised and fields set in. The main action is blue, and what destroys is red with a sign
- Tables, views, functions, queries and the other things of a database have icons in colour, in the lists, on tabs and in the search
- The database is chosen in the side panel, above the list that it decides. One menu beside the filter makes things, imports, exports and backs up
- The bar at the top says which connection is open, how it is and what Safe Mode does. Beside it are New query, the search, the diagram, the activity of the server, the terminal and the panel of the row
- A new version is told by a small card at the bottom right, with the first things that are new, and no more by a button at the top. **Later** hides it until the next day or a newer version
- Rows start right below the tabs. How they are shown, Add row, the pages, Filter and Columns are in one bar below them, and what is not saved has its own bar above that
- Each filter is a line with its own Apply, and green if the rows follow it. Apply All uses all that are ticked. ⌘F shows the filters, and ⇧⌘F finds text in the loaded rows
- The panel of a row has each value below its name and type, with a menu of what fits, such as a calendar. **Linked rows** in it lists what the row belongs to, and what belongs to the row. Space shows the panel

## 0.1.1

- Cassandra and ScyllaDB: keyspaces, tables, views and types, rows with filters and pages, and changes that are only made if the row is as it was loaded. The app asks before a filter reads the whole cluster
- The window opens in less than half the time, and the logos of the databases are there from the first moment

## 0.1.0

- Trino: its catalogs, schemas, tables and views, rows with filters and pages, and queries that stop on the server
- Links to a saved connection, a table with its filter, a query or a page of the settings. The app shows what a link wants, and waits for you
- A link to a server that is saved already says so, and a file with exported connections opens from the Finder
- Debug functions and procedures of PostgreSQL line by line, with breakpoints, variables and calls
- **Services** in the app's menu gives the selected SQL to other apps
- A map of the points, lines and areas in the rows, without asking any server for it
- `bloodtable query -c Shop "select …"` in Terminal, in scripts and in Shortcuts, with the connections of the app
- The menu of a right click opens once, where the pointer is, and a right click elsewhere opens the menu of what is there
- Connect to MongoDB replica sets and `mongodb+srv://`, Redis and Valkey Sentinel and Cluster, and OpenSearch
- Backups and saved queries can run by the clock, also while the app is closed
- Boards of tiles with filters, more kinds of charts, a grid to arrange, undo, pictures, and files for Git
- A slow query says why it is slow and which index may help, and on PostgreSQL you can try that index without keeping it
- Every state has a symbol and a word: Safe Mode, the connection, an open transaction, how a query or an export ended. A tab whose query ended while you were elsewhere is marked
- The strip of tabs scrolls smoothly, and scrollbars of rows react to the pointer
- Tabs look like tabs: lines are between them, and the open one goes over into what it shows. A line also sets off the side panel
- An app to install, with updates that install after a click, links to connections, and files opened from the Finder
- The app can lock itself while you are away, and Touch ID or the password of the Mac unlocks it
- Vim keys in the editor and in the rows, and Emacs keys in the editor, if you choose them in the settings
- Each database has its logo, in the list of connections and wherever you choose one
- Controls are beside what they change: Run is below the editor, and filters are above their lists
- Buttons that are only a symbol say what they do when the pointer rests on them
- AI apps such as OpenCode can use your connections over MCP, as far as you let them
- Log in with Microsoft Entra, AWS IAM or Kerberos, and find the databases of an AWS account
- Several windows, for tabs, connections and single values
- Drop files on the window, and drag rows to other apps
- Terminal tabs with a shell, the client of the database, or a shell on its SSH server
- Numbers of the server, slow queries and tiles beside its sessions, and live messages of PostgreSQL, Redis and Valkey
- Change tables in the diagram, and export it as a picture, Mermaid, DOT or DBML
- Open a DBML file as the SQL that makes its tables
- Save several databases at once
- Projects, linked folders and encrypted exports for connections, and passwords of other apps
- Hide values until they are revealed
- Keys like those of TablePlus, and other icons for the Dock
- New versions download by themselves if you want, say what is new, and bring back the connections that were open
- Themes: well-known ones, your own, and those of VS Code
- Folders of SQL files in the list of queries, with Git
- Join tables without writing SQL
- Table health with fixes to read, and insights from the history of queries
- A list of all used tabs while Control is held
- Open, change and save CSV, TSV, JSON and Excel files
- Copy tables and rows to another connection, compare rows and results, and make up test rows
- Several carets, folding and long lines that wrap in the editor
- Earlier versions of saved queries, folders for queries and tables, and buttons of the toolbar that you choose
- Import into new tables, update rows that exist, and a report of the rows that were refused
- Databases and schemas can be made, renamed and dropped; maintenance and stored views
- Search in the settings, options for each kind of export, and Parquet through DuckDB
- MongoDB, Elasticsearch, libSQL, CockroachDB, TiDB, DuckDB and ClickHouse beside PostgreSQL, MySQL, MariaDB, SQL Server, SQLite, Redis and Valkey
