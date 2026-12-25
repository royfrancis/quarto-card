# Repository Guide

This repository contains a Quarto shortcode extension that renders Bootstrap-style cards in HTML, RevealJS, Typst and Word, and a Quarto website that documents and exercises it.

## Read First

- Use [README.md](README.md) for public behavior, installation, options, and format limitations.
- Use [_extensions/card/README.md](_extensions/card/README.md) for the extension architecture and maintenance guidance.
- Use [usage.qmd](usage.qmd) for progressive examples and [changelog.md](changelog.md) for release history.

## Source Boundaries

- Treat `_extensions/card/` as production extension source.
- Keep `_extensions/card/card.lua` as a thin orchestration layer.
- Route set option resolution, variants, and constants to `_modules/config.lua`.
- Route reading cards from YAML, kwargs, or JSON, and per-card validation, to `_modules/items.lua`.
- Route output to one renderer per format: `render_html.lua` (HTML and RevealJS), `render_typst.lua`, `render_docx.lua`, `render_fallback.lua`. `render.lua` only detects the format and dispatches.
- Route dependency registration to `_modules/dependencies.lua` and shared parsing, escaping, length, and block helpers to `_modules/utils.lua`.
- Treat `playground.qmd` as an experimental OJS mirror of the HTML renderer, not the production shortcode contract. When the HTML markup or class names in `render_html.lua` change, update the playground too.
- Do not edit `docs/`; Quarto generates it.

## Implementation Conventions

- Follow the Lua module pattern: local `M` table, local helpers, relative `require('./x')`, and LuaDoc annotations on public functions.
- Use `snake_case` internally and hyphenated names (`image-position`) at the user boundary. Normalize in `items.lua` and `config.lua`.
- Apply defaults only when a value is `nil`; explicit `false` is meaningful.
- Emit images as `pandoc.Image` nodes (via `utils.image_block`), never raw `<img>`, so Quarto resolves, copies, and embeds them.
- Card content stays Pandoc blocks between raw wrappers (HTML, Typst, OpenXML) so Quarto features inside cards keep working. Escape every user string placed in raw output.
- HTML colors come from CSS variables with chained fallbacks (`--bs-*`, then `--r-*`, then a neutral value). Do not hard-code theme colors in `card.css`.
- Keep expected input failures render-safe. Invalid input produces the format's styled error block, never an aborted render.
- Preserve source precedence: inline kwargs override YAML set options.

## Documentation Style

- Do not hard-wrap prose lines at a fixed column. Let a paragraph or list item flow as a single line.
- Do not use em dashes anywhere. Use a comma, a colon, parentheses, or a separate sentence instead.

## Validation

- Requires Quarto 1.5 or newer.
- Run `quarto render` directly so it exercises the checked-in extension. Do not run CI's step that adds this extension locally because it installs the remote extension first. The site theme comes from quarto-brand-kelp, which CI adds with `quarto add`. Add it locally too if `_extensions/kelp/` is missing.
- Every test page shows the YAML and the shortcode call as code blocks above the rendered cards. The test-only shortcode `_test-show.lua` (`{{< show id >}}`) reads the call text from `_test-calls.txt` (or `_test-errors-calls.txt`) and the literal YAML from `_test-cards.yml` (or `_test-errors.yml`), shows both, then renders the call. To add a test case, add the YAML set, a `# id` entry in the calls file, and a `{{< show id >}}` in the body.
- All test documents share `_test-cards.yml`, `_test-calls.txt` and `_test-body.qmd`: `test.qmd` (HTML with a light and dark theme), `test-theme.qmd`, `test-no-theme.qmd`, `test-revealjs.qmd`, `test-typst.qmd`, `test-docx.qmd`, and `test-errors.qmd`.
- Rendering is a smoke check. Inspect the HTML and RevealJS output in a browser (including the dark toggle and a narrow window), the Typst PDF, and the Word file. Error fixtures are supposed to render successfully with error blocks. Rendering `test-errors.qmd` prints one `ERROR ... _json.lua` line from `quarto.json.decode` for the malformed `items` fixture; the shortcode catches it and shows an error block, so it is expected.

## Updating

- Update the version in `_extensions/card/_extension.yml` and the dependency version in `_modules/dependencies.lua`.
- Document changes in `changelog.md`, `README.md`, `_extensions/card/README.md`, and `usage.qmd`.
- Prefer spaces over tabs.
- Do not run git commit.
