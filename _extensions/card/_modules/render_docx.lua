--- Word rendering. Cards are tables written as raw OpenXML around Pandoc blocks,
--- so borders, shading, and nested layout tables are fully controlled.
--- @module card._modules.render_docx

local utils = require('./utils')
local config = require('./config')

local M = {}

local PAGE_WIDTH_TWIPS = 9360 -- 6.5in text width, used for fixed grid widths only
local BORDER = "DEE2E6"
local HEADER_FILL = "F1F3F5"

local function raw(out, xml)
  out:insert(pandoc.RawBlock("openxml", xml))
end

--- Build a w:tblW / w:tcW element from a parsed length.
--- @param tag string
--- @param len table|nil
--- @return string
local function width_el(tag, len)
  if len == nil then return string.format('<w:%s w:w="5000" w:type="pct"/>', tag) end
  local kind, value = utils.docx_length(len)
  if kind == "pct" and value > 5000 then value = 5000 end
  return string.format('<w:%s w:w="%d" w:type="%s"/>', tag, value, kind)
end

--- Approximate fraction of the page width a card occupies, used to size images.
--- @param len table|nil
--- @param fraction number
--- @return number
local function width_fraction(len, fraction)
  if len == nil then return fraction end
  local kind, value = utils.docx_length(len)
  if kind == "pct" then return fraction * math.min(value / 5000, 1) end
  return math.min(value / PAGE_WIDTH_TWIPS, 1)
end

--- Open a table cell.
--- @param opts table `{ fill, width, borders, margins = { l, r, t, b } }`
--- @return string
local function tc_open(opts)
  local m = opts.margins or { l = 140, r = 140, t = 100, b = 100 }
  local parts = { "<w:tc><w:tcPr>", opts.width or '<w:tcW w:w="5000" w:type="pct"/>' }
  if opts.span and opts.span > 1 then parts[#parts + 1] = string.format('<w:gridSpan w:val="%d"/>', opts.span) end
  if opts.borders then parts[#parts + 1] = "<w:tcBorders>" .. opts.borders .. "</w:tcBorders>" end
  if opts.fill then
    parts[#parts + 1] = string.format('<w:shd w:val="clear" w:color="auto" w:fill="%s"/>', opts.fill)
  end
  parts[#parts + 1] = string.format(
    '<w:tcMar><w:top w:w="%d" w:type="dxa"/><w:left w:w="%d" w:type="dxa"/><w:bottom w:w="%d" w:type="dxa"/><w:right w:w="%d" w:type="dxa"/></w:tcMar>',
    m.t, m.l, m.b, m.r)
  parts[#parts + 1] = "</w:tcPr>"
  return table.concat(parts)
end

local TC_CLOSE = "</w:tc>"
local EMPTY_PARA = '<w:p><w:pPr><w:spacing w:before="0" w:after="0" w:line="20" w:lineRule="exact"/><w:rPr><w:sz w:val="2"/></w:rPr></w:pPr></w:p>'

local function border_el(side, color)
  return string.format('<w:%s w:val="single" w:sz="4" w:space="0" w:color="%s"/>', side, color)
end

--- Append blocks as one table row/cell, ending with an empty paragraph when the content ends in a table.
--- @param out pandoc.Blocks
--- @param cell_xml string
--- @param content pandoc.Blocks
local function row(out, cell_xml, content)
  raw(out, "<w:tr>" .. cell_xml)
  out:extend(content)
  raw(out, EMPTY_PARA .. TC_CLOSE .. "</w:tr>")
end

--- Render one card.
--- @param card table
--- @param fraction number fraction of the page width available to this card
--- @return pandoc.Blocks
function M.card(card, fraction)
  local out = pandoc.Blocks({})
  local v = card.variant and config.VARIANTS[card.variant] or nil
  local border = v and v.fill:sub(2) or BORDER
  local header_fill = v and v.tint:sub(2) or HEADER_FILL
  local body_fill = (v and not card.outline) and v.tint:sub(2) or nil
  if v and card.outline then header_fill = nil end

  local borders = ""
  for _, side in ipairs({ "top", "left", "bottom", "right" }) do
    borders = borders .. border_el(side, border)
  end

  local horizontal = card.image and (card.image_position == "left" or card.image_position == "right")
  local card_fraction = width_fraction(card.width, fraction)
  -- A horizontal card gives 36% of its width to the image column.
  local image_share = horizontal and 0.36 or 1
  local img_width = string.format("%.2fin", math.max(card_fraction * image_share * 6.5 - 0.3, 0.5))
  local total = PAGE_WIDTH_TWIPS * card_fraction
  local grid
  if horizontal then
    local a, b = math.floor(total * 0.36), math.floor(total * 0.64)
    if card.image_position == "right" then a, b = b, a end
    grid = string.format('<w:gridCol w:w="%d"/><w:gridCol w:w="%d"/>', a, b)
  else
    grid = string.format('<w:gridCol w:w="%d"/>', math.floor(total))
  end
  local span = horizontal and 2 or 1

  raw(out, '<w:tbl><w:tblPr>' .. width_el("tblW", card.width)
    .. '<w:tblBorders>' .. borders .. '</w:tblBorders><w:tblLayout w:type="fixed"/></w:tblPr>'
    .. '<w:tblGrid>' .. grid .. '</w:tblGrid>')

  local sep = function(side) return border_el(side, border) end

  if card.header then
    row(out, tc_open({ fill = header_fill, borders = sep("bottom"), span = span }), card.header)
  end

  local body = pandoc.Blocks({})
  if card.title then body:extend(utils.make_bold(card.title)) end
  if card.subtitle then body:extend(utils.make_emph(card.subtitle)) end
  if card.body then body:extend(card.body) end
  if card.link then
    body:insert(pandoc.Plain({ pandoc.Link({ pandoc.Str(card.link_text) }, card.link) }))
  end
  local image_row = function()
    row(out, tc_open({ margins = { l = 0, r = 0, t = 0, b = 0 } }),
      pandoc.Blocks({ utils.image_block(card, { width = img_width }) }))
  end

  if horizontal then
    local image_cell = tc_open({ width = '<w:tcW w:w="1800" w:type="pct"/>', margins = { l = 0, r = 0, t = 0, b = 0 } })
    local body_cell = tc_open({ width = '<w:tcW w:w="3200" w:type="pct"/>', fill = body_fill })
    local image_blocks = pandoc.Blocks({ utils.image_block(card, { width = img_width }) })
    raw(out, "<w:tr>")
    if card.image_position == "left" then
      raw(out, image_cell); out:extend(image_blocks); raw(out, EMPTY_PARA .. TC_CLOSE)
      raw(out, body_cell); out:extend(body); raw(out, EMPTY_PARA .. TC_CLOSE)
    else
      raw(out, body_cell); out:extend(body); raw(out, EMPTY_PARA .. TC_CLOSE)
      raw(out, image_cell); out:extend(image_blocks); raw(out, EMPTY_PARA .. TC_CLOSE)
    end
    raw(out, "</w:tr>")
  else
    if card.image and card.image_position ~= "bottom" then image_row() end
    if #body > 0 then row(out, tc_open({ fill = body_fill }), body) end
    if card.image and card.image_position == "bottom" then image_row() end
  end

  if card.footer then
    row(out, tc_open({ fill = header_fill, borders = sep("top"), span = span }), card.footer)
  end

  raw(out, "</w:tbl>")
  return out
end

--- Render a set of cards, as a borderless layout table when there is more than one column.
--- @param cards table
--- @param set table
--- @return pandoc.Blocks
function M.set(cards, set)
  local out = pandoc.Blocks({})
  local columns = math.min(set.columns, #cards)
  if set.layout == "stack" then columns = 1 end
  local set_fraction = 1
  if set.width then set_fraction = width_fraction(set.width, 1) end
  local gap_twips = select(2, utils.docx_length(set.gap))
  if select(1, utils.docx_length(set.gap)) == "pct" then gap_twips = 240 end
  local half = math.floor(gap_twips / 2)

  if columns == 1 then
    for i, card in ipairs(cards) do
      out:extend(M.card(card, set_fraction))
      out:insert(pandoc.RawBlock("openxml", EMPTY_PARA))
    end
    return out
  end

  local col_pct = math.floor(5000 / columns)
  local fraction = set_fraction / columns
  local grid = {}
  for i = 1, columns do
    grid[i] = string.format('<w:gridCol w:w="%d"/>', math.floor(PAGE_WIDTH_TWIPS * fraction))
  end
  raw(out, '<w:tbl><w:tblPr>' .. width_el("tblW", set.width) .. '<w:tblLayout w:type="fixed"/>'
    .. '<w:tblCellMar><w:left w:w="' .. half .. '" w:type="dxa"/><w:right w:w="' .. half .. '" w:type="dxa"/></w:tblCellMar>'
    .. '</w:tblPr><w:tblGrid>' .. table.concat(grid) .. '</w:tblGrid>')

  local i = 1
  while i <= #cards do
    raw(out, "<w:tr>")
    for c = 1, columns do
      local cell = tc_open({
        width = string.format('<w:tcW w:w="%d" w:type="pct"/>', col_pct),
        margins = { l = half, r = half, t = half, b = half },
      })
      raw(out, cell)
      if cards[i] then
        out:extend(M.card(cards[i], fraction))
      end
      raw(out, EMPTY_PARA .. TC_CLOSE)
      i = i + 1
    end
    raw(out, "</w:tr>")
  end
  raw(out, "</w:tbl>")
  out:insert(pandoc.RawBlock("openxml", EMPTY_PARA))
  return out
end

--- Render an error message.
--- @param msg string
--- @return pandoc.Plain
function M.error(msg)
  return pandoc.Plain({ pandoc.Strong({ pandoc.Str("Card Error: " .. msg) }) })
end

return M
