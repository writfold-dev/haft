# /usage, the screen

`/usage` opens a screen of its own, as Claude Code's does: what is left of the limits, with meters and reset times; a calendar of use by day; this session by agent; and the record by model. Three tabs: an Overview of one page, this session by agent, and the record by model. Only figures a provider stated or the harness counted are drawn; nothing is guessed, and the harness asks no endpoint for it (on a ChatGPT plan it asks OpenAI's Codex CLI). The design is the [usage RFC](../rfcs/2026-12-31-surface-visuals-and-look-plates.md) as amended on 22 December 2026; the rules for a meter and a day cell are in [language.md](language.md#meters-and-day-cells) and the four heat tones in [palette.md](palette.md). Tracker: #877. The screen and its Session tab: #961. The record: #883. The calendar and the Models tab: #884. What is left: #880, #881, #879, #882, #1115. The owner chose the Overview in two columns on 22 December 2026. The screen, its three tabs, the calendar and what is left are built.

Generated deterministically by [`render.py`](render.py) from [`src/usage.txt`](src/usage.txt); do not edit SVGs by hand.

| Screen | Spec Status |
|---|---|
| [/usage: Overview, as built](#overview) | target (1.0) |
| [What is left, with an API key](#overviewkey) | target (1.0) |
| [What is left, when nothing was stated](#overviewnone) | target (1.0) |
| [What is left, on a ChatGPT plan](#overviewplan) | target (1.0) |
| [The calendar, on the first day](#overviewfirst) | target (1.0) |
| [/usage: Session](#session) | target (1.0) |
| [/usage: Models](#models) | target (1.0) |
| [Overview under 96 columns, drawn at sixty](#overview60) | target (1.0) |
| [Overview without UTF-8](#overviewascii) | target (1.0) |
| [Session at sixty columns](#session60) | target (1.0) |
| [Session, before the first request](#sessionfirst) | target (1.0) |
| [Session without colour, in ASCII](#sessionascii) | target (1.0) |
| [A day cell, by what the terminal can draw](#cells) | target (1.0) |
| [Session on a short terminal](#short) | target (1.0) |
| [/usage: several providers](#overviewmulti) | target (1.0) |

<a id="overview"></a>
## /usage: Overview, as built

**Target (1.0).** The calendar and the figures: #884. What is left: #881, #1115.

What is left and today's use stand across the top. Under them, from 96 columns, this session and the models stand at the left, the calendar of use by day and its four figures at the right. The figures are made up.

![/usage: Overview, as built](usage/overview.svg)

<a id="overviewkey"></a>
## What is left, with an API key

**Target (1.0).** The reader for an API key: #880. The meters and the share left: #881, #1115.

A window is named by the provider's own word. The share and the meter show what is left; the counts are the provider's.

![What is left, with an API key](usage/overviewkey.svg)

<a id="overviewnone"></a>
## What is left, when nothing was stated

**Target (1.0).** No statement, a refusal, and a window that ended: #881, #1115.

No meter is drawn from nothing. The section keeps its place, says why it is empty and where the numbers are. A refusal for a limit repeats the provider's words.

![What is left, when nothing was stated](usage/overviewnone.svg)

<a id="overviewplan"></a>
## What is left, on a ChatGPT plan

**Target (1.0).** Asking Codex: #1114. The screen: #1115.

The numbers are Codex's, with the time it answered. The longest window stands first. `r` asks again. The figures are made up.

![What is left, on a ChatGPT plan](usage/overviewplan.svg)

<a id="overviewfirst"></a>
## The calendar, on the first day

**Target (1.0).** The first day of the record: #884.

One lit cell. The days before the record began are blank, not zero, and the screen says when it began. A lone day is the busiest day, so it is the top level.

![The calendar, on the first day](usage/overviewfirst.svg)

<a id="session"></a>
## /usage: Session

**Target (1.0).** The screen and this tab: #961.

What this session used, by agent, in the provider's own numbers, with the numbers in columns. A count the provider did not report is left blank and said. Each line names the model, and when more than one was used, rows under the sum give each model's share: a plan's limits are counted per model (#976).

![/usage: Session](usage/session.svg)

<a id="models"></a>
## /usage: Models

**Target (1.0).** The record by model: #884. The record: #883.

The whole record by model: each model's share of the tokens, then its requests, the days it was used and its tokens in and out. The requests a provider did not report are counted, and the record says where it is and what it holds.

![/usage: Models](usage/models.svg)

<a id="overview60"></a>
## Overview under 96 columns, drawn at sixty

**Target (1.0).** The narrow rule: #961, #884. The limits: #881. Drawn at 60 columns.

Below 96 columns the same sections stand in one column, in the order what is left, activity, this session, by model, and scroll. The calendar shows as many weeks as fit, the newest at the right: twenty-six at sixty columns. A number and a day are never cut.

![Overview under 96 columns, drawn at sixty](usage/overview60.svg)

<a id="overviewascii"></a>
## Overview without UTF-8

**Target (1.0).** The three drawings of a day: #884.

A day is its quarter as a digit, and a day with no use a dash. In sixteen colours or with `NO_COLOR` it is a bar of four heights.

![Overview without UTF-8](usage/overviewascii.svg)

<a id="session60"></a>
## Session at sixty columns

**Target (1.0).** The narrow rule of the table: #961. Drawn at 60 columns.

Under 80 columns the meter has twelve cells, the cached column goes and the headings lose `tokens`. A number is never cut, and the columns stay right-aligned.

![Session at sixty columns](usage/session60.svg)

<a id="sessionfirst"></a>
## Session, before the first request

**Target (1.0).** The screen: #961.

The tab keeps its shape and says under its headings that there is nothing yet. No zero is drawn for what was not counted.

![Session, before the first request](usage/sessionfirst.svg)

<a id="sessionascii"></a>
## Session without colour, in ASCII

**Target (1.0).** The screen: #961.

The meter is # and . as the context meter is, and the selected tab is its >.

![Session without colour, in ASCII](usage/sessionascii.svg)

<a id="cells"></a>
## A day cell, by what the terminal can draw

**Target (1.0).** The three drawings of one level: #884.

One Thursday row of twenty weeks, three ways. With tones, a square whose size says light or heavy and whose tone says the quarter. Without colour, or in sixteen colours, a bar whose height is the quarter. In ASCII, the digit. The level is never said by colour alone.

![A day cell, by what the terminal can draw](usage/cells.svg)

<a id="short"></a>
## Session on a short terminal

**Target (1.0).** Scrolling: #961.

The tab row and the key line stay; what is between them scrolls. The key line says which rows are shown, as the pager does, and names the scroll keys only while the body does not fit.

![Session on a short terminal](usage/short.svg)

<a id="overviewmulti"></a>
## /usage: several providers

**Target (1.0).** Per-provider blocks, full provider/id names, and 60-column layout: #1126.

When more than one provider is signed in, "What is left" holds one block per signed-in provider (the session's first), each naming who stated the numbers and when; a provider stating nothing shows one line with its page. "By model" and the Models tab name models in full (`provider/id`) and group by provider. At 60 columns every provider keeps its heading and tightest window.

![/usage: several providers](usage/overviewmulti.svg)
