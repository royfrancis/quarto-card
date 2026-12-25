--- Typst rendering. Raw Typst openers and closers are emitted around Pandoc blocks.
--- @module card._modules.render_typst

local utils = require('./utils')
local config = require('./config')

local M = {}

local BORDER = "#dee2e6"
local HEADER_FILL = "#f1f3f5"

--- Emit a raw Typst block.
--- @param out pandoc.Blocks
--- @param code string
local function raw(out, code)
  out:insert(pandoc.RawBlock("typst", code))
end

--- Wrap blocks in a Typst block with padding and optional fill.
--- @param out pandoc.Blocks
--- @param content pandoc.Blocks|nil
--- @param opts table `{ fill = hex, border = "top"|"bottom", border_color = hex }`
local function section(out, content, opts)
  if content == nil then return end
  local parts = { "width: 100%", "above: 0pt", "below: 0pt", "inset: (x: 10pt, y: 7pt)" }
  if opts.fill then table.insert(parts, string.format('fill: rgb("%s")', opts.fill)) end
  if opts.border then
    table.insert(parts, string.format('stroke: (%s: 0.75pt + rgb("%s"))', opts.border, opts.border_color))
  end
  raw(out, "#block(" .. table.concat(parts, ", ") .. ")[")
  out:extend(content)
  raw(out, "]")
end

--- Append an edge to edge image without line-height gaps around it.
--- @param out pandoc.Blocks
--- @param card table
local function image(out, card)
  raw(out, "#block(width: 100%, above: 0pt, below: 0pt)[#set text(size: 0.1pt)")
  out:insert(utils.image_block(card, { width = "100%" }))
  raw(out, "]")
end

--- Resolve the colors of a card.
--- @param card table
--- @return table
local function palette(card)
  local v = card.variant and config.VARIANTS[card.variant] or nil
  local p = { border = BORDER, header_fill = HEADER_FILL, text = nil, fill = nil }
  if v then
    p.border = v.fill
    if card.outline then
      p.header_fill = nil
      p.text_header = v.fill
    else
      p.fill = v.fill
      p.text = v.text
      p.header_fill = nil
    end
  end
  return p
end

--- Render one card as blocks.
--- @param card table
--- @param width string|nil Typst width of the card (defaults to 100%)
--- @return pandoc.Blocks
function M.card(card, width)
  local out = pandoc.Blocks({})
  local p = palette(card)
  local card_width = (card.width and utils.typst_length(card.width)) or width or "100%"

  local opts = {
    "width: " .. card_width,
    "breakable: false",
    "clip: true",
    "radius: 4pt",
    string.format('stroke: 0.75pt + rgb("%s")', p.border),
  }
  if p.fill then table.insert(opts, string.format('fill: rgb("%s")', p.fill)) end
  local prefix = ""
  if p.text then prefix = string.format('#set text(fill: rgb("%s"))\n', p.text) end
  if card.align then prefix = prefix .. string.format("#set align(%s)\n", card.align) end

  raw(out, "#block(" .. table.concat(opts, ", ") .. ")[\n" .. prefix)

  section(out, card.header, { fill = p.header_fill, border = "bottom", border_color = p.border })

  local body = pandoc.Blocks({})
  if card.title then body:extend(utils.as_paragraphs(utils.make_bold(card.title))) end
  if card.subtitle then body:extend(utils.as_paragraphs(utils.make_emph(card.subtitle))) end
  if card.body then body:extend(utils.as_paragraphs(card.body)) end
  if card.link then
    body:insert(pandoc.Plain({ pandoc.Link({ pandoc.Str(card.link_text) }, card.link) }))
  end

  local horizontal = card.image and (card.image_position == "left" or card.image_position == "right")
  if horizontal then
    -- Image and text side by side; the image column is 36% of the card.
    local left = card.image_position == "left"
    raw(out, string.format("#grid(columns: %s, align: horizon, [", left and "(36%, 1fr)" or "(1fr, 36%)"))
    if left then image(out, card) else section(out, body, {}) end
    raw(out, "], [")
    if left then section(out, body, {}) else image(out, card) end
    raw(out, "])")
  else
    if card.image and card.image_position ~= "bottom" then image(out, card) end
    if #body > 0 then section(out, body, {}) end
    if card.image and card.image_position == "bottom" then image(out, card) end
  end

  section(out, card.footer, { fill = p.header_fill, border = "top", border_color = p.border })
  raw(out, "]")
  return out
end

--- Render a set of cards.
--- @param cards table
--- @param set table
--- @return pandoc.Blocks
function M.set(cards, set)
  local out = pandoc.Blocks({})
  local columns = math.min(set.columns, #cards)
  if set.layout == "stack" then columns = 1 end
  local gap = utils.typst_length(set.gap) or "12pt"
  local width = set.width and utils.typst_length(set.width) or "100%"

  raw(out, string.format("#block(width: %s, above: 1em, below: 1em)[", width))
  if columns == 1 then
    for i, card in ipairs(cards) do
      out:extend(M.card(card))
      if i < #cards then raw(out, string.format("#v(%s)", gap)) end
    end
  else
    raw(out, string.format("#grid(columns: (1fr,) * %d, gutter: %s, [", columns, gap))
    for i, card in ipairs(cards) do
      out:extend(M.card(card, "100%"))
      if i < #cards then raw(out, "], [") end
    end
    raw(out, "])")
  end
  raw(out, "]")
  return out
end

--- Render an error message.
--- @param msg string
--- @return pandoc.RawBlock
function M.error(msg)
  return pandoc.RawBlock("typst",
    string.format('#text(fill: rgb("#721c24"))[*Card Error:* %s]', (msg:gsub("[%[%]#$@*_<>\\]", "\\%0"))))
end

return M
