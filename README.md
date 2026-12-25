# quarto-card [![deploy](https://github.com/royfrancis/quarto-card/actions/workflows/main.yml/badge.svg)](https://github.com/royfrancis/quarto-card/actions/workflows/main.yml)

A Quarto extension to add Bootstrap-style cards to HTML, RevealJS, Typst and Word documents

![](preview.webp)

## Features

- Works in `html`, `revealjs`, `typst` and `docx` (other formats get a plain fallback).
- Optional header, title, subtitle, body, footer, image and link button.
- Image on top, bottom, left, right or as an overlay.
- Variants, outline cards, text alignment, per card width.
- Card sets with responsive columns. Several sets per page.
- Follows Bootstrap themes, light/dark mode and the RevealJS theme.

## Install

- Requires Quarto >= 1.5.0
- In the root of the Quarto project, run in the terminal:

```bash
quarto add royfrancis/quarto-card
```

## Usage

Define a set of cards in the document YAML and place it anywhere with the `card` shortcode:

````markdown
---
card:
  - intro:
      - header: Featured
        title: Card title
        subtitle: Card subtitle
        image: img/photo.png
        body: |
          The body accepts **any Quarto content**: lists, tables, callouts, code.
        footer: Updated 3 mins ago
        link: https://quarto.org
        link-text: Read more
---

{{< card intro >}}
````

A single card can also be defined inline:

````markdown
{{< card title="Hello" body="A card with a **markdown** body." footer="Footer" width="18rem" >}}
````

For more examples, see the [documentation](https://royfrancis.github.io/quarto-card/) and the [playground](https://royfrancis.github.io/quarto-card/playground.html).

## Options

### Card fields

| Field | Description |
|-------|-------------|
| `header` | Optional header text above the card. |
| `title` | Card title. |
| `subtitle` | Muted text under the title. |
| `body` | Card content, any Quarto markdown. |
| `footer` | Optional footer text. |
| `image` | Path or URL of an image. |
| `image-alt` | Alt text of the image. |
| `image-position` | `top` (default), `bottom`, `left`, `right`, `overlay`. |
| `link` | URL of a button shown at the end of the body. |
| `link-text` | Button text. Default `Open`. |
| `variant` | `primary`, `secondary`, `success`, `danger`, `warning`, `info`, `light`, `dark`. |
| `outline` | `true` for an outline card instead of a filled one. |
| `align` | Text alignment: `left`, `center`, `right`. |
| `width` | Width of the card, for example `20rem`, `300px`, `50%`. |
| `id` | HTML id of the card. |
| `class` | Extra CSS classes (HTML). |

A card needs at least one of `header`, `title`, `subtitle`, `body`, `footer` or `image`.

### Set options

Set options are shortcode kwargs, or keys next to `cards:` in the YAML entry. Kwargs win over YAML.

| Option | Default | Description |
|--------|---------|-------------|
| `columns` | `3` | Maximum cards per row (1 to 12). |
| `min-width` | `16rem` | Smallest card width before wrapping (HTML). |
| `gap` | `1rem` | Space between cards. |
| `width` | full width | Width of the whole set, for example `80%`. |
| `equal-height` | `true` | Cards in a row share the same height (HTML). |
| `layout` | `grid` | `stack` puts one card per row. |
| `variant`, `outline`, `align`, `image-position` | none | Defaults for cards that do not set their own. |
| `id`, `class` | none | HTML id and extra classes of the set. |

````markdown
card:
  - team:
      columns: 2
      gap: 1.5rem
      variant: primary
      cards:
        - title: One
        - title: Two
````

## Formats

| Feature | HTML | RevealJS | Typst | Word |
|---------|------|----------|-------|------|
| Responsive grid | yes | yes | fixed columns | fixed columns |
| Theme and light/dark colors | yes | RevealJS theme | no | no |
| Variants and outline | yes | yes | yes | tinted header and border |
| Image `top`, `bottom`, `left`, `right` | yes | yes | yes | yes |
| Image `overlay` | yes | yes | placed on top | placed on top |
| `equal-height`, `class` | yes | yes | ignored | ignored |

Other formats get a plain fallback (bold title, content, a rule between cards).

## Styling

In HTML and RevealJS, cards have rounded corners and a soft shadow. Adjust them with CSS variables, for example in a custom stylesheet:

```` css
.quarto-card-set {
  --quarto-card-radius: 0.5rem;
  --quarto-card-shadow: none;
}
````

## Limitations

- Executable code cells do not run inside a card body. In YAML, use `~~~` fences for code blocks because Quarto consumes backtick fences in the document header.
- With a single inline card, `width`, `id` and `class` apply to the card. For a card set they apply to the set unless set on a card.
- A percentage card `width` is relative to the card's column.

## Acknowledgements

- [Bootstrap](https://getbootstrap.com/docs/4.0/components/card/)
- [Quarto](https://quarto.org/)

---

2027 • Roy Francis
