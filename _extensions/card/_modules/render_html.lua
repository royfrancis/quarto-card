--- HTML and RevealJS rendering. Raw HTML wrappers are emitted around Pandoc blocks so card content
--- keeps full Quarto processing (images, tables, code, callouts).
--- @module card._modules.render_html

local utils = require('./utils')

local M = {}

--- Emit a raw HTML block.
--- @param blocks pandoc.Blocks
--- @param html string
local function raw(blocks, html)
  blocks:insert(pandoc.RawBlock("html", html))
end

--- Wrap blocks in a div with the given classes.
--- @param out pandoc.Blocks
--- @param class string
--- @param content pandoc.Blocks|nil
local function wrap(out, class, content)
  if content == nil then return end
  raw(out, '<div class="' .. class .. '">')
  out:extend(content)
  raw(out, "</div>")
end

--- Build the class list of a card.
--- @param card table
--- @return string
local function card_classes(card)
  local classes = { "quarto-card", "quarto-card-img-" .. card.image_position }
  if card.variant then table.insert(classes, "quarto-card-variant-" .. card.variant) end
  if card.outline then table.insert(classes, "quarto-card-outline") end
  if card.align then table.insert(classes, "quarto-card-align-" .. card.align) end
  if card.image == nil then table.insert(classes, "quarto-card-no-img") end
  for _, c in ipairs(card.classes) do table.insert(classes, c) end
  return table.concat(classes, " ")
end

--- Append the title, subtitle, body and link of a card.
--- @param out pandoc.Blocks
--- @param card table
local function main_content(out, card)
  if card.title then wrap(out, "quarto-card-title", utils.make_bold(card.title)) end
  if card.subtitle then wrap(out, "quarto-card-subtitle", card.subtitle) end
  if card.body then wrap(out, "quarto-card-text", card.body) end
  if card.link then
    raw(out, string.format(
      '<div class="quarto-card-links"><a class="quarto-card-link" href="%s">%s</a></div>',
      utils.escape_html(card.link), utils.escape_html(card.link_text)))
  end
end

--- Render one card as blocks.
--- @param card table
--- @return pandoc.Blocks
function M.card(card)
  local out = pandoc.Blocks({})
  local cell_style = ""
  if card.width then
    cell_style = string.format(' style="width:%s;max-width:100%%"', utils.css_length(card.width))
  end
  raw(out, '<div class="quarto-card-cell' .. (card.width and " quarto-card-has-width" or "") .. '"' .. cell_style .. ">")
  raw(out, string.format('<div class="%s"%s>', card_classes(card),
    card.id and (' id="' .. card.id .. '"') or ""))

  if card.image_position == "overlay" and card.image then
    out:insert(utils.image_block(card, { classes = { "quarto-card-img" } }))
    raw(out, '<div class="quarto-card-overlay-content">')
    wrap(out, "quarto-card-header", card.header)
    raw(out, '<div class="quarto-card-body">')
    main_content(out, card)
    raw(out, "</div>")
    wrap(out, "quarto-card-footer", card.footer)
    raw(out, "</div>")
  else
    wrap(out, "quarto-card-header", card.header)
    local has_main = card.title or card.subtitle or card.body or card.link
    if card.image and (card.image_position == "left" or card.image_position == "right") then
      raw(out, '<div class="quarto-card-row">')
      raw(out, '<div class="quarto-card-media">')
      out:insert(utils.image_block(card, { classes = { "quarto-card-img" } }))
      raw(out, "</div>")
      if has_main then
        raw(out, '<div class="quarto-card-body">')
        main_content(out, card)
        raw(out, "</div>")
      end
      raw(out, "</div>")
    else
      if card.image and card.image_position == "top" then
        raw(out, '<div class="quarto-card-media">')
        out:insert(utils.image_block(card, { classes = { "quarto-card-img" } }))
        raw(out, "</div>")
      end
      if has_main then
        raw(out, '<div class="quarto-card-body">')
        main_content(out, card)
        raw(out, "</div>")
      end
      if card.image and card.image_position == "bottom" then
        raw(out, '<div class="quarto-card-media">')
        out:insert(utils.image_block(card, { classes = { "quarto-card-img" } }))
        raw(out, "</div>")
      end
    end
    wrap(out, "quarto-card-footer", card.footer)
  end

  raw(out, "</div>")
  raw(out, "</div>")
  return out
end

--- Render a set of cards.
--- @param cards table
--- @param set table resolved set options
--- @return pandoc.Blocks
function M.set(cards, set)
  local out = pandoc.Blocks({})
  local columns = math.min(set.columns, #cards)
  local classes = { "quarto-card-set", "quarto-card-layout-" .. set.layout }
  if not set.equal_height then table.insert(classes, "quarto-card-auto-height") end
  for _, c in ipairs(set.classes) do table.insert(classes, c) end

  local style = {
    "--quarto-card-columns:" .. tostring(columns),
    "--quarto-card-min-width:" .. utils.css_length(set.min_width),
    "--quarto-card-gap:" .. utils.css_length(set.gap),
  }
  if set.width then
    table.insert(style, "width:" .. utils.css_length(set.width))
    table.insert(style, "max-width:100%")
  end

  raw(out, string.format('<div class="%s"%s style="%s">', table.concat(classes, " "),
    set.id and (' id="' .. set.id .. '"') or "", table.concat(style, ";")))
  for _, card in ipairs(cards) do
    out:extend(M.card(card))
  end
  raw(out, "</div>")
  return out
end

--- Render an error message.
--- @param msg string
--- @return pandoc.RawBlock
function M.error(msg)
  return pandoc.RawBlock("html",
    '<div class="quarto-card-error"><strong>Card Error:</strong> ' .. utils.escape_html(msg) .. "</div>")
end

return M
