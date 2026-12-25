---
title: Versions
format: html
toc: true
---

## v1.1.0

- 25-Dec-2026
- Cards have rounded corners and a soft shadow in HTML and RevealJS. Both can be changed with the CSS variables `--quarto-card-radius` and `--quarto-card-shadow`
- CSS classes and variables start with `quarto-card` instead of `qc`
- Fix: the text was indented in narrow cards with an image on the left or right
- Added a presentation page

## v1.0.0

- 23-Dec-2026
- Initial release.
- `card` shortcode renders a set of one or more cards in HTML, RevealJS, Typst and Word. Other formats get a plain fallback.
- Cards are defined in document YAML (`card:` key, one entry per label) or inline with kwargs and an `items` JSON payload.
- Card parts: optional `header`, `title`, `subtitle`, `body`, `footer`, `image` and a `link` button. The body accepts any Quarto content (lists, tables, callouts, code, images, shortcodes).
- Images can be placed `top`, `bottom`, `left`, `right` or as an `overlay` (HTML).
- Bootstrap-like `variant` colors, `outline` style and text `align`.
- Responsive layout: `columns`, `min-width`, `gap`, `equal-height`, `layout: stack`, and per card or per set `width`.
- Follows Bootstrap themes and light/dark mode in HTML, and the RevealJS theme in presentations.
- Invalid input renders a styled error block instead of aborting the render.
- Test documents for every format, each showing the YAML and shortcode used above the rendered cards, and a playground page.
