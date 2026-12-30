# codeedit

A code editor widget for [Blood](https://blood-lang.org)'s `ui` package.

It has line numbers, coloured text, mouse and keyboard selection, undo and redo, automatic
indentation and macOS shortcuts, several carets, and it handles wide characters and emoji. You choose the colours,
so it works for any language.

`Look` has the font, the width of a tab, and whether there are line numbers.

The last two lists are places to mark, such as those that a search found, and parts that can run by
themselves. Each part has a symbol beside its first line. `pair` frames two characters, such as brackets that belong together.

Option and a click add a caret, and a drag with Option selects a block of columns. The main caret is the one that was set last:
`selection()` is about that one, and `selections()` and `selected()` about all. `apply` also takes `SelectNext`, `SelectEvery`,
`CaretAbove` and `CaretBelow`, for which the app chooses the keys. `Escape` leaves the main caret.

Not included yet: line wrapping, and showing text while an input method
is still composing it. It rescans the text on every frame, so it suits files up to a few thousand
lines.

## Use

```blood
let editor = codeedit.Editor.new("select 1")

// In `draw`, at a fixed size. `colors` is a list of `codeedit.Highlight`:
codeedit.view(mut v, "sql", editor, 600.0, 300.0, ui.Theme.dark(), colors, [], [], { move event => Msg.Edit(event) }, { i => Msg.RunPart(i) })

// In `on`, when a `Msg.Edit(event)` arrives:
editor.apply(event.action, event.frame)
```

`Menu` comes with a right click, and has the place in the window for a menu that you draw.

The editor does not touch the clipboard. On `Copy` and `Cut`, put `editor.selected()` on it. On
`Paste`, apply `Insert` with its text.

## Code

| File | Contents |
|---|---|
| `src/text.blood` | Finding lines, words and columns |
| `src/rows.blood` | The rows on the screen, and moving between them |
| `src/editor.blood` | Editor state and the actions that change it |
| `src/carets.blood` | Several carets, and changes at all of them |
| `src/search.blood` | Finding, replacing, and changes of whole lines |
| `src/view.blood` | Painting and input |

Tests sit beside each file. Run them with `blood test`.
