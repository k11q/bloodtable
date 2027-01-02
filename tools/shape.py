#!/usr/bin/env python3
"""Counts what makes code hard to read. The limits are what is left, and may only become smaller.

tools/shape.py          compares with the limits
tools/shape.py NAME     lists the places of one of them, such as `tools/shape.py conditions`
"""
import collections, glob, os, re, sys

LIMITS = {
    # Lines with three or more statements.
    "crowded": 0,
    # Functions of more than 50 lines.
    "long": 0,
    # Functions with something six or more steps in.
    "deep": 0,
    # Conditions with four or more parts that mix `&&` and `||`. A plain list of what must all hold reads from left to right, so it is not counted.
    "conditions": 0,
    # Functions with six or more parameters.
    "parameters": 0,
    # Blocks of four lines that are there more than once.
    "copies": 0,
}
# How many fields the largest structs may have. `Settings` stays flat, because it is the file with the settings.
FIELDS = {"App": 39, "Workspace": 38, "Tab": 38, "Settings": 78}
GIVEN = ("vim_cases",)
# Functions that may be long or deep, and why splitting them would make them harder to follow.
LISTS = "One entry for each command, in the order of the menu."
SETTINGS = "One line for each setting."
STAY = {
    "App.on": "One arm for each message.",
    "App.on_form": "One arm for each message.",
    "App.on_home": "One arm for each message.",
    "App.on_lists": "One arm for each message.",
    "Workspace.on": "One arm for each message.",
    "Workspace.on_people": "One arm for each message.",
    "Workspace.on_chore": "One arm for each message.",
    "Workspace.on_design": "One arm for each message.",
    "Workspace.on_diagram": "One arm for each message.",
    "draw_box": "One box of the diagram, where each part is placed with the same ten measures.",
    "Workspace.on_filter": "One arm for each message.",
    "Workspace.on_row_menu": "One arm for each action.",
    "mongo_do": "One arm for each request.",
    "mysql_do": "One arm for each request.",
    "postgres_do": "One arm for each request.",
    "sqlite_do": "One arm for each request.",
    "postgres_visit": "The life of one connection, which closes at the end however that comes.",
    "sqlite_serve": "The life of one open file, which closes at the end however that comes.",
    "mongo_import": "One transaction, which ends where it began, with a count of what is in already.",
    "helper": "A program in Python, line by line.",
    "Workspace.on_side": "One arm for each message.",
    "Workspace.on_tabs": "One arm for each message.",
    "grant": "One arm for each wish.",
    "run_app": "It closes the channels and threads that it opens, in this order.",
    "logo_of": "One drawing for each database.",
    "App.has_dialog": "One long question, and each part names a dialog.",
    "App.file_commands": LISTS,
    "App.edit_commands": LISTS,
    "App.view_commands": LISTS,
    "App.navigate_commands": LISTS,
    "App.query_commands": LISTS,
    "data_commands": LISTS,
    "database_commands": LISTS,
    "draw_over": "One line for each menu and dialog, in the order in which they lie over each other.",
    "focus_id": "One line for each field of the window.",
    "Setting.label": SETTINGS,
    "Setting.chosen": SETTINGS,
    "Setting.pick": SETTINGS,
    "Hrana.run": "The steps of one conversation with the server, where each needs what the last one left.",
    "read_lines": "One pass over the file that remembers where it is.",
    "Editor.change": "One arm for each action of the editor.",
    "Emacs.run": "One arm for each action of the editor.",
    "Vim.do": "One arm for each key of Vim.",
    "Vim.do_selected": "One arm for each key of Vim.",
    "Vim.way": "One arm for each key of Vim.",
    "collection_call": "One arm for each command.",
    "holds": "One arm for each kind of column.",
    "write_kind": "One arm for each kind of column.",
    "pattern_of": "One pass over the text that remembers where it is.",
    "avro_value": "One pass over the text that remembers where it is.",
    "Reader.read_column": "One pass over the text that remembers where it is.",
    "Reader.read_sources": "One pass over the text that remembers where it is.",
    "complete": "One pass over the text that remembers where it is.",
    "read_server": "One pass over the text that remembers where it is.",
    "paint_text": "Each step needs the measures of those before it.",
    "Vim.obey": "Each step needs what the command before it left.",
    "Work.waste": "Each sum needs most of the others.",
    "layered": "The steps share the order that they change.",
    "layers_of": "The steps share the order that they change.",
}


# Files with the same four lines somewhere, where one piece of code for both would be harder to follow.
DRIVERS = "Each driver has its own errors and effects. Stage 8 looks at them again."
APART = {
    "app/connections/kerberos.blood packages/httpwire/src/wire.blood": "The helper for Kerberos passes on bytes between two sides, and shares no code with a client.",
    "app/documents/documents.blood app/documents/sources.blood": "Two kinds of documents. What they share is in `Edits.with_fields`.",
    "app/main.blood app/schedule/clock_run.blood": "Each opens its own channels, and closes them where they were opened.",
    "app/rows/edits.blood app/rows/edits.blood": "The first lines of the same work for two kinds of SQL.",
    "app/session/clickhouse.blood app/session/elastic.blood app/session/influx_wire.blood": DRIVERS,
    "app/session/compare.blood app/session/dump.blood": DRIVERS,
    "app/session/dynamo_wire.blood app/session/influx_wire.blood": DRIVERS,
    "app/workspace/workspace.blood packages/connections/src/model.blood": "One arm for each database.",
    "packages/connections/src/draft.blood packages/connections/src/model.blood": "What is typed in the form, and what is kept.",
    "packages/dbml/src/dbml.blood packages/structure/src/structure.blood": "A plan says less about a table than a database does, and the package knows nothing of SQL.",
    "packages/elastic/src/tokens.blood packages/mongosh/src/statements.blood": "Two packages that know nothing of each other.",
    "packages/httpwire/src/wire.blood packages/httpwire/src/wire.blood": "The stream is moved out and must be put back, which only the same function can do.",
    "packages/sqltext/src/elastic.blood packages/sqltext/src/mongo.blood": "One arm for each kind of token.",
}

def bare(text):
    """The text without comments and without what is in quotes, so that only code is counted. A text in quotes may go over several lines."""
    out, i, quoted, inside = [], 0, False, []
    while i < len(text):
        c = text[i]
        if c == "\n":
            out.append(c)
        elif quoted:
            if c == "\\" or text.startswith("$$", i):
                i += 1
            elif text.startswith("${", i):
                inside.append(0)
                quoted = False
                i += 1
            elif c == '"':
                quoted = False
                out.append('"')
        elif c == "'" and re.match(r"'(\\.[^']*|[^\\'])'", text[i:]):
            i += len(re.match(r"'(\\.[^']*|[^\\'])'", text[i:]).group(0)) - 1
            out.append("0")
        elif text.startswith("//", i):
            i = text.find("\n", i) if "\n" in text[i:] else len(text)
            continue
        elif c == '"':
            quoted = True
            out.append('"')
        elif inside and c == "}" and inside[-1] == 0:
            inside.pop()
            quoted = True
        else:
            if inside:
                inside[-1] += {"{": 1, "}": -1}.get(c, 0)
            out.append(c)
        i += 1
    return "".join(out)


def functions(lines):
    """Each function: its name, its first line, and its lines."""
    at = 0
    while at < len(lines):
        m = re.match(r"(?:pub |priv )?fn ([\w.]+)", lines[at])
        if m:
            depth, end, opened = 0, at, False
            while end < len(lines):
                depth += lines[end].count("{") - lines[end].count("}")
                opened = opened or "{" in lines[end]
                if opened and depth == 0 and (end + 1 == len(lines) or not lines[end + 1].startswith((" ", "}", ")"))):
                    break
                end += 1
            yield m.group(1), at, lines[at:end + 1]
            at = end
        at += 1

# Functions that may have six or more parameters, and why fewer would not make them clearer.
WIDGET = "A widget: all of it is on the line that draws it, and nothing of it belongs together anywhere else."
CELL = "A cell of the structure is named by its section, its row and its column, as in all functions beside it."
MANY = {
    "tool": WIDGET,
    "dialog": WIDGET,
    "draw_items": WIDGET,
    "named_field": WIDGET,
    "file_button": WIDGET,
    "ask": WIDGET,
    "draw_ends": WIDGET,
    "draw_nothing": WIDGET,
    "draw_split": WIDGET,
    "draw_sql": WIDGET,
    "choices": WIDGET,
    "draw_task_page": WIDGET,
    "draw_picks": WIDGET,
    "view": WIDGET,
    "Structure.set": CELL,
    "Structure.before": CELL,
    "Structure.differs": CELL,
    "Picturing.mark": "A shape: its place, its size and its colour.",
    "handle": "The windows, the workers, the programs, the message, the commands and the links are separate things, and four of them change.",
    "count_rows": "Four are the fields of one request, which as a whole would bring a case that never happens.",
}


def parameters(text):
    """How many parameters the function has that begins this text. All that draws gets the view and the theme, so those two are not counted.
    A comma between the lines of a closure, as in `|str, str|`, separates what the closure gets, and `->` closes nothing."""
    text = re.sub(r",\s*\)", ")", text.replace("->", " "))
    m = re.match(r"(?:pub |priv )?fn [\w.]+(?:<[^(]*>)?\(", text)
    depth, count, some, own, inside = 1, 0, False, "", False
    for c in text[m.end():] if m else "":
        inside ^= c == "|"
        if c in "([{<":
            depth += 1
        elif c in ")]}>":
            depth -= 1
        if depth == 0:
            break
        some = some or not c.isspace()
        count += c == "," and depth == 1 and not inside
        own += c if depth == 1 else " "
    return count + some - len(re.findall(r"\bmut v: ui\.View|\btheme: (?:ui\.)?Theme\b", own))


def condition(text):
    """The condition that begins this text. It ends before a block, or where the list or the call around it closes."""
    depth = 0
    for i, c in enumerate(text):
        depth += (c in "([") - (c in ")]")
        if depth < 0 or c == "{":
            return text[:i]
    return text


def measure():
    found = collections.defaultdict(list)
    blocks, fields, needed = collections.defaultdict(list), {}, set()
    files = [f for top in ("app", "packages") for f in glob.glob(top + "/**/*.blood", recursive=True)]
    for f in sorted(files):
        if f.endswith(("_tests.blood", "package.blood")) or "zz_peek" in f or any(g in f for g in GIVEN):
            continue
        lines = [x.rstrip() for x in bare(open(f, encoding="utf-8").read()).split("\n")]
        for n, x in enumerate(lines, 1):
            if x.count("; ") >= 2:
                found["crowded"].append(f"{f}:{n}")
        for m in re.finditer(r"\b(?:if|while) ", "\n".join(lines)):
            joins = re.findall(r"&&|\|\|", condition("\n".join(lines)[m.end():]))
            if len(joins) >= 3 and len(set(joins)) == 2:
                line = "\n".join(lines)[:m.start()].count("\n") + 1
                found["conditions"].append(f"{f}:{line}")
        for name, at, body in functions(lines):
            place = f"{f}:{at + 1} {name}"
            deep = max((len(x) - len(x.lstrip())) // 4 for x in body if x) >= 6
            if name in STAY:
                needed.update([name] if deep or len(body) > 50 else [])
            else:
                found["long"] += [f"{place} {len(body)}"] if len(body) > 50 else []
                found["deep"] += [place] if deep else []
            if parameters(" ".join(body[:12])) >= 6:
                if name in MANY:
                    needed.add(name)
                else:
                    found["parameters"].append(place)
        for m in re.finditer(r"(?ms)^pub struct (\w+) \{\n(.*?)^\}", "\n".join(lines)):
            if m.group(1) in FIELDS and f.startswith("app/"):
                fields[m.group(1)] = len(re.findall(r"(?m)^    (?:pub|priv) ", m.group(2)))
        kept = [(n, x.strip()) for n, x in enumerate(open(f, encoding="utf-8"), 1)]
        kept = [(n, x) for n, x in kept if len(x) > 12 and not x.startswith("//")]
        for k in range(len(kept) - 3):
            blocks["\n".join(x for _, x in kept[k:k + 4])].append(f"{f}:{kept[k][0]}")
    for v in blocks.values():
        pair = " ".join(x.split(":")[0] for x in v)
        if pair in APART:
            needed.add(pair)
        elif len(v) > 1:
            found["copies"].append(" ".join(v))
    return found, fields, (STAY.keys() | MANY.keys() | APART.keys()) - needed


def main():
    os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
    found, fields, idle = measure()
    if len(sys.argv) > 1:
        print("\n".join(found[sys.argv[1]]))
        return 0
    bad = 0
    for name in sorted(idle):
        print(f"{name} needs no exception any more. Take it out of tools/shape.py.")
        bad = 1
    now = [(k, len(found[k]), v) for k, v in LIMITS.items()] + [(f"fields of {k}", fields.get(k, 0), v) for k, v in FIELDS.items()]
    for name, count, limit in now:
        if count != limit:
            print(f"{name}: {count}, and tools/shape.py says {limit}. " + ("Mend the new ones." if count > limit else "Write the smaller number there."))
            bad = 1
    return bad


sys.exit(main())
