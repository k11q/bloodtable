# codeedit

A code editor widget for [Blood](https://blood-lang.org)'s `ui` package.

It has line numbers, coloured text, mouse and keyboard selection, undo and redo, automatic
indentation and macOS shortcuts, several carets, and it handles wide characters and emoji. You choose the colours,
so it works for any language.

`Look` has the font and its size, the width of a tab, whether there are line numbers, and what is said below. With `bare`, it is a field for
a form.

`Marks` has the colours and all places to mark. `found` are those that a search found. Each of `parts` has a symbol beside its first line,
and a click on it comes as `Action.Run` with the number of the part. `pair` frames two characters, such as brackets that belong together.

Option and a click add a caret, and a drag with Option selects a block of columns. The main caret is the one that was set last:
`selection()` is about that one, and `selections()` and `selected()` about all. `apply` also takes `SelectNext`, `SelectEvery`,
`CaretAbove` and `CaretBelow`, for which the app chooses the keys. `Escape` leaves the main caret.

With `folds` in `Look`, the `blocks` in `Marks` can be folded: a symbol in the margin hides the lines between the first and the
last. `toggle_fold`, `fold_all` and `unfold_all` are for keys, and `pointed_fold` says which hidden lines the pointer is on, to show
them. Folding never changes the text, and a caret in hidden lines opens them.

With `wrap` in `Look`, long lines go on in the next row. `light` marks the line with the caret, and `signs` shows spaces and tabs.

The `flaws` in `Marks` are underlined, and `Editor.pointed` says which one the pointer is on, so that you can show what is wrong with it.

`Vim` and `Emacs` are the keys of those editors. Keep one in your state and set `keys` in `Look`. Keys then come as
`Action.Stroke`, which you give to `press`. It answers with what only the app can do, such as copying and saving. After every other
action, call `Vim.typed`, or call `Emacs.turned` before it. `caret_place` is the place for the window of an input method.
`vim_cases.py` compares Vim's behaviour with the real one and writes `src/vim_cases.blood`.

Not included yet: showing text while an input method
is still composing it. It rescans the text on every frame, so it suits files up to a few thousand
lines.

## Use

```blood
let editor = codeedit.Editor.new("select 1")

// In `draw`, at a fixed size:
codeedit.view(mut v, "sql", editor, ui.Size { w: 600.0, h: 300.0 }, ui.Theme.dark(), { move event => Msg.Edit(event) })

// The same with colours. `colors` is a list of `codeedit.Highlight`:
codeedit.view(
    mut v, "sql", editor, ui.Size { w: 600.0, h: 300.0 }, ui.Theme.dark(), { move event => Msg.Edit(event) }, codeedit.Look { wrap: true },
    codeedit.Marks { colors }
)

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
| `src/folds.blood` | Hiding lines |
| `src/search.blood` | Finding, replacing, and changes of whole lines |
| `src/view.blood` | Painting and input |
| `src/vim*.blood` | Vim keys: modes, motions, text objects, insert mode, command line, mappings |
| `src/emacs.blood` | Emacs keys |

Tests sit beside each file. Run them with `blood test`.
