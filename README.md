# Better Coverage Calculator

[Ironmon Tracker](https://github.com/besteon/Ironmon-Tracker) extension. Adds a "Delta" mode to the Coverage Calculator for testing one-for-one type swaps against your current set.

## What it does

- New **Delta** button next to Add / Clear on the Coverage Calc screen. Active when you have 2–4 single types picked.
- Press it → pick one replacement type from the grid (your current types sit read-only at the top so you can see what you're working with).
- The result screen shows a table: rows are the effectiveness buckets (`0x`, `1/4x`, `1/2x`, `1x`, `2x`, `4x`); columns are `Base` (your current set) and one column per original type showing the count if that type were swapped for the one you picked.
- Cells are colored green if the swap moved the count up vs Base, red if down.
- With 3–4 original types, a pager at the bottom lets you flip between two pages of two columns each.
- The replacement type you picked is shown at the bottom-left of the result screen (labeled `New type`) so you don't lose track of it across pages.

## Screenshots

Overview with your current types:

![Overview](screenshots/overview-types.png)

Delta picker — your current types sit read-only at the top, pickable types below:

![Pick a type](screenshots/delta-pick-a-type.png)

Result view, page 1 and page 2:

![Results page 1](screenshots/delta-results-1.png)
![Results page 2](screenshots/delta-results-2.png)

## Install

In the Tracker, open the Extensions screen and click **Install a new extension**. Paste this repo's URL:

```
https://github.com/yukisaka0/better-coverage-calculator-extension
```

Then enable the extension in the list.

Manual fallback: download `BetterCoverageCalculator.lua` from this repo, drop it into your Tracker's `extensions/` folder, then enable it in the Tracker UI.

## Requires

[RoguemonExpansion](https://github.com/Drumstix42/Roguemon-Expansion) must be enabled — this extension reuses its coverage-table calculation.
