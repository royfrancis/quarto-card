--- @module utils
--- Shared helpers for parsing, coercion, escaping, lengths, and block conversion.

local M = {}

--- Check if a value is empty after string conversion.
--- @param value any
--- @return boolean
function M.is_empty(value)
  return value == nil or pandoc.utils.stringify(value) == ""
end

--- Escape text for safe use in HTML content and attributes.
--- @param s string
--- @return string
function M.escape_html(s)
  local out = tostring(s)
  out = out:gsub("&", "&amp;")
  out = out:gsub("<", "&lt;")
  out = out:gsub(">", "&gt;")
  out = out:gsub('"', "&quot;")
  out = out:gsub("'", "&#39;")
  return out
end

--- Escape text for use inside a Typst string literal.
--- @param s string
--- @return string
function M.escape_typst_string(s)
  local out = tostring(s)
  out = out:gsub("\\", "\\\\")
  out = out:gsub('"', '\\"')
  return out
end

--- Strip one pair of surrounding single or double quotes.
--- @param s string|nil
--- @return string|nil
function M.strip_surrounding_quotes(s)
  if s == nil or #s < 2 then return s end

  local first = s:sub(1, 1)
  local last = s:sub(-1)
  if (first == '"' and last == '"') or (first == "'" and last == "'") then
    return s:sub(2, -2)
  end

  return s
end

--- Read a shortcode kwarg as an unquoted string.
--- @param kwargs table
--- @param key string
--- @return string
function M.get_kwarg(kwargs, key)
  if kwargs[key] == nil then return "" end
  return M.strip_surrounding_quotes(pandoc.utils.stringify(kwargs[key])) or ""
end

--- Convert any scalar (string, number, boolean, Pandoc meta value) to a trimmed string.
--- @param value any
--- @return string|nil
function M.to_string(value)
  if value == nil then return nil end
  if type(value) == "boolean" then return tostring(value) end
  local s = pandoc.utils.stringify(value)
  s = s:match("^%s*(.-)%s*$")
  if s == "" then return nil end
  return s
end

--- Parse a boolean-like value. Accepts booleans and true/false strings (any case).
--- @param value any
--- @return boolean|nil
function M.parse_bool(value)
  if value == nil then return nil end
  if type(value) == "boolean" then return value end
  local s = M.to_string(value)
  if s == nil then return nil end
  s = s:lower()
  if s == "true" or s == "yes" then return true end
  if s == "false" or s == "no" then return false end
  return nil
end

--- Validate shortcode labels.
--- @param label string
--- @return boolean
function M.is_valid_label(label)
  return label:find("^[%w%-_]+$") ~= nil
end

--- Produce a short deterministic hex string from content for auto-labelling (djb2).
--- @param s string
--- @return string
function M.hash_string(s)
  local hash = 5381
  for i = 1, #s do
    hash = (hash * 33 + string.byte(s, i)) % 0x100000000
  end
  return string.format("%08x", hash)
end

--- Reduce a user supplied class string to safe, space separated class tokens.
--- @param value any
--- @return string[]
function M.class_tokens(value)
  local tokens = {}
  local s = M.to_string(value)
  if s == nil then return tokens end
  for token in s:gmatch("%S+") do
    if token:find("^[%w%-_]+$") then
      table.insert(tokens, token)
    end
  end
  return tokens
end

--- Validate an element id.
--- @param value any
--- @return string|nil
function M.safe_id(value)
  local s = M.to_string(value)
  if s ~= nil and s:find("^[%w%-_:.]+$") then return s end
  return nil
end

-- Lengths ---------------------------------------------------------------

local LENGTH_UNITS = {
  px = true, rem = true, em = true, ["%"] = true, pt = true,
  cm = true, mm = true, ["in"] = true, vw = true, ch = true,
}

--- Parse a length such as `18rem`, `50%`, `300px` or `300` (px).
--- @param value any
--- @return table|nil `{ num = number, unit = string }`, or nil when invalid
function M.parse_length(value)
  local s = M.to_string(value)
  if s == nil then return nil end
  local num, unit = s:match("^(%d*%.?%d+)%s*([%a%%]*)$")
  if num == nil then return nil end
  if unit == "" then unit = "px" end
  unit = unit:lower()
  if not LENGTH_UNITS[unit] then return nil end
  return { num = tonumber(num), unit = unit }
end

--- Format a parsed length for CSS.
--- @param len table
--- @return string
function M.css_length(len)
  return string.format("%s%s", tostring(len.num), len.unit)
end

--- Format a parsed length for Typst. Returns nil when no sensible equivalent exists.
--- @param len table
--- @return string|nil
function M.typst_length(len)
  local n, u = len.num, len.unit
  if u == "px" then return string.format("%.2fpt", n * 0.75) end
  if u == "rem" or u == "em" then return string.format("%sem", tostring(n)) end
  if u == "%" or u == "vw" then return string.format("%s%%", tostring(n)) end
  if u == "ch" then return string.format("%.2fem", n * 0.5) end
  return string.format("%s%s", tostring(n), u)
end

--- Convert a parsed length to Word units.
--- @param len table
--- @return string type "pct" (fiftieths of a percent) or "dxa" (twentieths of a point)
--- @return integer value
function M.docx_length(len)
  local n, u = len.num, len.unit
  if u == "%" or u == "vw" then return "pct", math.floor(n * 50 + 0.5) end
  local twips
  if u == "px" then twips = n * 15
  elseif u == "rem" or u == "em" then twips = n * 240
  elseif u == "pt" then twips = n * 20
  elseif u == "cm" then twips = n * 567
  elseif u == "mm" then twips = n * 56.7
  elseif u == "in" then twips = n * 1440
  elseif u == "ch" then twips = n * 120
  else twips = n * 15 end
  return "dxa", math.floor(twips + 0.5)
end

-- Content ---------------------------------------------------------------

--- Parse a markdown string into blocks using Quarto's reader (callouts, shortcodes, etc.).
--- @param text string
--- @return pandoc.Blocks
local function markdown_to_blocks(text)
  local ok, blocks = pcall(quarto.utils.string_to_blocks, text)
  if not ok or blocks == nil then
    blocks = pandoc.read(text, "markdown").blocks
  end
  return pandoc.Blocks(blocks)
end

--- Convert a value into Pandoc Blocks. A single paragraph becomes Plain so no paragraph spacing is added.
--- @param value any
--- @return pandoc.Blocks|nil nil when the value is empty
function M.content_to_blocks(value)
  if value == nil then return nil end
  if M.is_empty(value) and pandoc.utils.type(value) ~= "Blocks" then return nil end

  local value_type = pandoc.utils.type(value)
  local blocks
  if value_type == "Inlines" then
    blocks = pandoc.Blocks({ pandoc.Plain(value) })
  elseif value_type == "Blocks" then
    blocks = pandoc.Blocks(value)
  elseif type(value) == "string" then
    blocks = markdown_to_blocks(value)
  else
    blocks = pandoc.Blocks({ pandoc.Plain({ pandoc.Str(pandoc.utils.stringify(value)) }) })
  end

  if #blocks == 1 and blocks[1].t == "Para" then
    blocks = pandoc.Blocks({ pandoc.Plain(blocks[1].content) })
  end
  if #blocks == 0 then return nil end
  return blocks
end

--- Turn top-level Plain blocks into paragraphs so adjacent parts do not run together.
--- @param blocks pandoc.Blocks
--- @return pandoc.Blocks
function M.as_paragraphs(blocks)
  local result = pandoc.Blocks({})
  for _, block in ipairs(blocks) do
    if block.t == "Plain" then
      result:insert(pandoc.Para(block.content))
    else
      result:insert(block)
    end
  end
  return result
end

--- Wrap top-level plain text and paragraphs in bold styling.
--- @param blocks pandoc.Blocks
--- @return pandoc.Blocks
function M.make_bold(blocks)
  local result = pandoc.Blocks({})
  for _, block in ipairs(blocks) do
    if block.t == "Plain" then
      result:insert(pandoc.Plain({ pandoc.Strong(block.content) }))
    elseif block.t == "Para" then
      result:insert(pandoc.Para({ pandoc.Strong(block.content) }))
    else
      result:insert(block)
    end
  end
  return result
end

--- Wrap top-level plain text and paragraphs in emphasis.
--- @param blocks pandoc.Blocks
--- @return pandoc.Blocks
function M.make_emph(blocks)
  local result = pandoc.Blocks({})
  for _, block in ipairs(blocks) do
    if block.t == "Plain" then
      result:insert(pandoc.Plain({ pandoc.Emph(block.content) }))
    elseif block.t == "Para" then
      result:insert(pandoc.Para({ pandoc.Emph(block.content) }))
    else
      result:insert(block)
    end
  end
  return result
end

--- Build an image block (Plain, so it is not promoted to a figure).
--- @param card table
--- @param attr table|nil extra attributes: { classes = {...}, width = "100%" }
--- @return pandoc.Plain
function M.image_block(card, attr)
  attr = attr or {}
  local kv = {}
  if attr.width then table.insert(kv, { "width", attr.width }) end
  local img = pandoc.Image(
    { pandoc.Str(card.image_alt or "") },
    card.image,
    "",
    pandoc.Attr("", attr.classes or {}, kv)
  )
  return pandoc.Plain({ img })
end

return M
