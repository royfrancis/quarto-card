# card Quarto Extension (Developer Guide)

## Purpose

The extension exposes a single shortcode, `card`, that renders a set of Bootstrap-style cards. Supported output: HTML, RevealJS, Typst and Word (docx). Other formats get a plain fallback.

## File Structure

| File | Responsibility |
|---|---|
| `card.lua` | Thin entrypoint. Resolves the label, loads cards, builds set options, renders, and converts errors into styled blocks. |
| `_modules/config.lua` | Variant colors, allowed values, defaults, and `build_set` (set level option resolution and validation). |
| `_modules/items.lua` | Reads cards from YAML (`meta.card`), kwargs (single card), or `items` JSON. Validates and normalizes each card. |
| `_modules/render.lua` | Detects the output format, registers HTML dependencies, and dispatches to a renderer. |
| `_modules/render_html.lua` | HTML and RevealJS markup. Raw `<div>` wrappers around Pandoc blocks. |
| `_modules/render_typst.lua` | Typst `#block` and `#grid` openers and closers around Pandoc blocks. |
| `_modules/render_docx.lua` | OpenXML tables (one per card, plus a borderless layout table for multiple columns) around Pandoc blocks. |
| `_modules/render_fallback.lua` | Plain blocks for any other format. |
| `_modules/dependencies.lua` | Registers `card.css` once per document. |
| `_modules/utils.lua` | Escaping, kwargs, booleans, lengths (CSS, Typst, Word), markdown to blocks, bold/emph helpers, image block. |
| `card.css` | HTML and RevealJS styles, scoped to `.quarto-card-set` and `.quarto-card`. |

## Runtime Flow

1. `render.detect_format()` returns `html`, `revealjs`, `typst`, `docx` or `fallback` and registers CSS for HTML targets.
2. `card.lua` resolves the label (positional or `label=`). With a label, cards come from `meta.card`. Without one, a single card is built from kwargs, or several from `items`.
3. `config.build_set` merges YAML set options with kwargs (kwargs win). With one inline card, `width`, `id` and `class` belong to the card and are removed from the set options.
4. `items.normalize_all` validates cards and applies set level defaults (`variant`, `outline`, `align`, `image-position`).
5. The renderer for the format returns Pandoc blocks. Any error at any step becomes `render.error(format, message)`.

## Design Notes

- **Content.** Text fields go through `quarto.utils.string_to_blocks`, so callouts and nested shortcodes work. Metadata values already arrive as Pandoc inlines or blocks. Backtick fences in YAML are dropped by Quarto before the extension sees them, so docs recommend `~~~`.
- **HTML layout.** Each card sits in a `.quarto-card-cell` that is a CSS container, so horizontal (left/right image) cards collapse by their own width. The set is a CSS grid: `repeat(auto-fit, minmax(min(100%, max(min-width, column share)), 1fr))`.
- **Colors.** `card.css` derives colors from `--bs-*` variables, then `--r-*` (RevealJS), then neutral fallbacks. `color-mix()` builds header and footer tints, so any Bootstrap theme and the dark toggle work without extra CSS. The card corner radius and shadow are the variables `--quarto-card-radius` (default `0.75rem`) and `--quarto-card-shadow`, set on `.quarto-card-set`. The link button keeps the theme radius `--quarto-card-link-radius`.
- **Typst.** Cards are `#block`s. Multiple columns use `#grid`, and left/right images use a two-column `#grid`. Images are wrapped in a zero-size-text block to avoid line-height gaps.
- **Word.** Raw OpenXML tables enable borders, shading and nested layout tables. Every cell ends with a tiny empty paragraph (required when the content ends in a table). Variant fills are tinted because paragraph text color cannot be set from raw cell XML.
- **Not supported.** `overlay` and `equal-height` outside HTML and RevealJS, executable code cells inside card bodies.
