# The accessible tree: the shell as text

Every window of the shell can be read as a tree of text: what each control is,
what it is called, what state it is in and where it sits. Qt serves it over
AT-SPI, the Linux accessibility bus, to a screen reader or to an agent that
would rather not look at a screenshot. Nothing is served while
`org.a11y.Status IsEnabled` is false, which is the default on a desktop with no
screen reader running.

Lint rule L19 (`scripts/lint-rules.js`) fails a control that has no place in it.

## What is already done for you

| Component | What it says about itself | What the call site adds |
| --- | --- | --- |
| `StyledText` | its text | nothing, or `Accessible.ignored: true` when a named control around it already says the same words |
| `Button` | its `text` and `detail`, checked, unavailable | `Accessible.name` when it only has an icon |
| `Toggle`, `Slider`, `Segments` | role, state, value, how to change it | always `Accessible.name`, the words of the row it sits in |
| `SearchField` | its placeholder and its text | nothing |
| `MenuRow`, `SettingsRowFrame`, `ActionMenu` | label, detail, selected | nothing |
| `SecretField` | its placeholder, never its text | nothing |
| `Icon` | nothing, a glyph is not a word | nothing |

## A control you draw yourself

Put the role on the item that is the control, not on its `MouseArea`:

    Item {
        id: tile

        Accessible.role: Accessible.Button
        Accessible.name: tile.label
        Accessible.onPressAction: tile.press()

The press action runs the same function a click runs, with the same guards: a
control that ignores a click while it is disabled ignores the press too.

- The name is the words on screen. With only an icon, it is what the control
  does, in two or three words: `Close`, `Next track`.
- State goes in `Accessible.checked` or `Accessible.selected`, never in the
  name.
- A `MouseArea` that only catches clicks, drags or hovers gets
  `Accessible.ignored: true`. So does a label inside a control that already
  carries the same words.
- An item that is not visible is not in the tree. A button that only fades in
  under the pointer keeps its role, name and press on an `Item` that is always
  visible, and only the drawing fades, as in `ClockCard.qml`.
- Setting a value from the tree asks for it and then puts the stand-in back to
  the real value, so a clamped or refused write never reads as done. See
  `components/Slider.qml`.
- A panel's outermost item is an `Accessible.Pane` (a dialog is an
  `Accessible.Dialog`) with the panel's name.
- A secret never enters the tree. Its `TextInput` is `Accessible.Client` and
  `Accessible.ignored`, and an empty `Item` beside it carries the
  `Accessible.EditableText` role and the name, as in
  `modules/controls/SecretField.qml`. Ignoring the field alone is not enough:
  when the item around it is an `EditableText`, Qt broadcasts the old and new
  text as the field clears. Leave `Accessible.passwordEdit` off, since Qt then
  drops the name as well.
- Setting `Accessible.name` where a component is used replaces the name the
  component gives itself.
