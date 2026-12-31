# Selecting and copying

Dragging selects, letting go copies (#873). These frames are the feedback around it (#953): what a selection looks like while it is made, what the status box says when the copy is done, what it says when the harness cannot know or the copy failed, and the same in the pager and in an opened agent. The rule in [language.md](language.md#the-frame): selected cells are reversed, so they read on any fill and without colour.

Generated deterministically by [`render.py`](render.py) from [`src/select.txt`](src/select.txt); do not edit SVGs by hand.

| Screen | Spec Status |
|---|---|
| [While a selection is made](#selecting) | target (1.0) |
| [After letting go](#copied) | target (1.0) |
| [What a selection copies](#copiedtext) | target (1.0) |
| [Selecting in the pager and in an opened agent](#selectpager) | target (1.0) |
| [A selection without colour](#selectascii) | target (1.0) |

<a id="selecting"></a>
## While a selection is made

**Target (1.0).** The words while the button is held: #953. Selecting itself: #873.

The selected cells are reversed, across tones and fills. While the button is held the status box counts what is selected and says what letting go does. Nothing is copied yet.

![While a selection is made](select/selecting.svg)

<a id="copied"></a>
## After letting go

**Target (1.0).** What confirms a copy, and what is said when the harness cannot know: #953.

The selection stays reversed until the next key or press, so what was copied can be seen, and the status box says how it went. A clipboard program that took the text is "copied". A terminal that was asked to take it cannot answer, so that is "sent". A failure is red, says why and what to do, and stays until a key.

![After letting go](select/copied.svg)

<a id="copiedtext"></a>
## What a selection copies

**Target (1.0).** The text of a copy: #953. With markdown's second part: #948.

What is copied is the text, not the chrome around it. The gutter of a code block, a quote's bar, the gutter of a result and a child's name in the pager are left out, the spaces a row was padded with go, and a line that was wrapped by the layout is one line again.

![What a selection copies](select/copiedtext.svg)

<a id="selectpager"></a>
## Selecting in the pager and in an opened agent

**Target (1.0).** Selecting in the pager: #953.

The same drag, the same reversed cells, and the pager's own line says how it went. Dragging past the first or last row scrolls. A child's name at the left of a pager row is not copied.

![Selecting in the pager and in an opened agent](select/selectpager.svg)

<a id="selectascii"></a>
## A selection without colour

**Target (1.0).** Reversed cells are an attribute, not a colour: #953.

With `NO_COLOR` the selection is still reversed, and the words are the same without their tone or their tick.

![A selection without colour](select/selectascii.svg)
