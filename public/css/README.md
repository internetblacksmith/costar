# CSS Architecture - CoStar

Plain CSS, no build step. The layout links every file below, in the order listed in `CoStarApp::STYLESHEETS` (`app.rb`), each with a version taken from its content. Do not use `@import`: an imported file has no version, so browsers would keep serving a stale copy.

## Directory Structure

```
css/
├── base/
│   ├── reset.css             # Browser reset, reduced-motion rule
│   ├── variables.css         # Design tokens (colours, glass surfaces, spacing, type)
│   └── typography.css        # Body, aurora background, page container, text defaults
└── components/
    ├── header.css            # Brand pill, tagline, Actors / Movies tabs
    ├── search.css            # Search card, fields, suggestions, chips, empty state
    ├── controls.css          # Buttons, Shared / All switch, connection orb, toast, errors
    ├── timeline.css          # Sticky comparison header and the vertical timeline
    ├── movies.css            # Movie cards on the timeline
    ├── movie-comparison.css  # Actor rows on the movies page
    ├── loading.css           # Loading state
    └── footer.css            # Attribution
```

## Design

**Theme: Glassmorphism Aurora.** A dark page with four blurred colour fields drifting behind translucent "glass" panels. The typeface is Inter.

- **Design tokens** live in `base/variables.css`. Components use the tokens, never raw colours, so the palette can change in one place.
- **Two side colours.** `--side-left` (teal) belongs to the first actor or movie and `--side-right` (violet) to the second. Cards, timeline dots, name underlines and role cards all take their accent from `--side`, which is how a card stays attributable after the layout collapses to one column.
- **Vertical timeline.** `timeline.css` draws one spine. On wide screens the first actor's movies sit to its left and the second actor's to its right; a shared movie is an orb on the spine joining both cards, and a movie only one of them made is a dot with a branch. At 768px and below the spine moves to the left edge and every card sits to its right.
- **Blur is rationed.** `backdrop-filter` is used on a handful of large panels only. Movie cards are translucent but not blurred, because a full filmography can show more than a hundred of them.
- **Responsive rules sit with their component**, in a `@media (max-width: 768px)` block at the end of each file.
- **Classes JavaScript relies on**: `.loaded` (image finished loading), `.stuck` (comparison header pinned), `.toast--open`, `.loading.show`, and the rows the Shared / All switch shows with `display: flex` (`.movie-row`) or `display: grid` (`.mc-actor-row`).

## Adding styles

1. Put the rule in the component file it belongs to; create a new file under `components/` only for a new component, and add it to `CoStarApp::STYLESHEETS`.
2. Use tokens from `base/variables.css` for colour, spacing, radius and motion.
3. Put the small-screen variant in that file's own media block.
