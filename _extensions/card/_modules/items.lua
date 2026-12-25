--- Card extraction from YAML metadata or shortcode kwargs, plus per-card validation.
--- @module card._modules.items

local utils = require('./utils')
local config = require('./config')

local M = {}

local TEXT_FIELDS = { "header", "title", "subtitle", "body", "footer" }
local STRING_FIELDS = { "image", "image-alt", "image-position", "link", "link-text", "variant", "align", "width", "id", "class" }

local KNOWN_FIELDS = { outline = true }
for _, f in ipairs(TEXT_FIELDS) do KNOWN_FIELDS[f] = true end
for _, f in ipairs(STRING_FIELDS) do KNOWN_FIELDS[f] = true end

--- Fast pre-check to avoid noisy parser errors for obviously non-JSON payloads.
--- @param text string
--- @return boolean
local function looks_like_json(text)
  local trimmed = text:match("^%s*(.-)%s*$") or ""
  local first, last = trimmed:sub(1, 1), trimmed:sub(-1)
  return (first == "[" and last == "]") or (first == "{" and last == "}")
end

--- Check whether a table looks like a single card definition.
--- @param t table
--- @return boolean
local function is_card_map(t)
  for k, _ in pairs(t) do
    if type(k) == "string" and KNOWN_FIELDS[k] then return true end
  end
  return false
end

--- Check whether a table is a list (integer keys only).
--- @param t table
--- @return boolean
local function is_list(t)
  return type(t) == "table" and #t > 0
end

--- Split a metadata/JSON entry into a card list and a set options map.
--- Accepts a list of cards, a `{ cards = [...], <set options> }` map, or a single card map.
--- @param entry any
--- @return table|nil, table|nil, string|nil cards, set options, error
local function split_entry(entry)
  if type(entry) ~= "table" or pandoc.utils.type(entry) == "Inlines" then
    return nil, nil, "entry must be a list of cards or a map with a 'cards' list."
  end
  if is_list(entry) then
    return entry, nil, nil
  end
  if entry.cards ~= nil then
    local cards = entry.cards
    if is_list(cards) then
      return cards, entry, nil
    end
    if type(cards) == "table" and is_card_map(cards) then
      return { cards }, entry, nil
    end
    return nil, nil, "'cards' must be a list."
  end
  if is_card_map(entry) then
    return { entry }, nil, nil
  end
  return nil, nil, "no cards found. Provide a list of cards or a 'cards' key."
end

--- Get cards by label from YAML metadata.
--- Supports both map form and list-of-maps form (same as the accordion extension).
--- @param meta table
--- @param label string
--- @return table|nil, table|nil, string|nil
function M.from_meta(meta, label)
  local meta_card = meta.card
  if meta_card == nil then
    return nil, nil, string.format("'%s': No 'card' entry found in document yaml metadata.", label)
  end

  local entry
  if type(meta_card) == "table" and meta_card[label] ~= nil then
    entry = meta_card[label]
  else
    for i = 1, #meta_card do
      local candidate = meta_card[i]
      if type(candidate) == "table" and candidate[label] ~= nil then
        entry = candidate[label]
        break
      end
    end
  end

  if entry == nil then
    return nil, nil, string.format("'%s': Card set not found in yaml metadata.", label)
  end

  local cards, set_meta, err = split_entry(entry)
  if err then return nil, nil, string.format("'%s': %s", label, err) end
  return cards, set_meta, nil
end

--- Get cards from shortcode kwargs: a single card from field kwargs, or an `items` JSON payload.
--- @param kwargs table
--- @return table|nil, table|nil, string|nil, boolean|nil cards, set options, error, single (true when one card was built from field kwargs)
function M.from_kwargs(kwargs)
  local items_json = utils.get_kwarg(kwargs, "items")

  local has_card_kwargs = false
  for _, f in ipairs(TEXT_FIELDS) do
    if utils.get_kwarg(kwargs, f) ~= "" then has_card_kwargs = true end
  end
  if utils.get_kwarg(kwargs, "image") ~= "" then has_card_kwargs = true end

  if items_json ~= "" and has_card_kwargs then
    return nil, nil, "Use either card kwargs (title, body, ...) or 'items', not both."
  end

  if items_json ~= "" then
    if not looks_like_json(items_json) then
      return nil, nil, "Failed to parse 'items' JSON string."
    end
    local ok, parsed = pcall(quarto.json.decode, items_json)
    if not ok or type(parsed) ~= "table" then
      return nil, nil, "Failed to parse 'items' JSON string."
    end
    local cards, set_meta, err = split_entry(parsed)
    if err then return nil, nil, err end
    return cards, set_meta, nil
  end

  if not has_card_kwargs then
    return nil, nil, "Provide a card label, card kwargs (title, body, image, ...) or 'items'."
  end

  local card = {}
  for _, f in ipairs(TEXT_FIELDS) do
    local v = utils.get_kwarg(kwargs, f)
    if v ~= "" then card[f] = (v:gsub("\\n", "\n")) end
  end
  for _, f in ipairs(STRING_FIELDS) do
    local v = utils.get_kwarg(kwargs, f)
    if v ~= "" then card[f] = v end
  end
  local outline = utils.get_kwarg(kwargs, "outline")
  if outline ~= "" then card.outline = outline end
  return { card }, nil, nil, true
end

--- Validate and normalize one raw card.
--- @param raw table
--- @param index integer
--- @param defaults table set level card defaults
--- @return table|nil, string|nil
function M.normalize(raw, index, defaults)
  if type(raw) ~= "table" then
    return nil, string.format("Card %d must be a map of fields.", index)
  end

  for k, _ in pairs(raw) do
    if type(k) == "string" and not KNOWN_FIELDS[k] then
      quarto.log.warning(string.format("card: Card %d has unknown field '%s' (ignored).", index, k))
    end
  end

  local card = {}
  for _, f in ipairs(TEXT_FIELDS) do
    card[f] = utils.content_to_blocks(raw[f])
  end
  for _, f in ipairs(STRING_FIELDS) do
    card[f:gsub("%-", "_")] = utils.to_string(raw[f])
  end

  -- Set level defaults for appearance fields.
  for _, f in ipairs({ "variant", "align", "image-position" }) do
    local key = f:gsub("%-", "_")
    if card[key] == nil and defaults[f] ~= nil then card[key] = utils.to_string(defaults[f]) end
  end
  local outline = raw.outline
  if outline == nil then outline = defaults.outline end
  if outline ~= nil then
    local b = utils.parse_bool(outline)
    if b == nil then return nil, string.format("Card %d: 'outline' must be true or false.", index) end
    card.outline = b
  else
    card.outline = false
  end

  if card.variant ~= nil then
    card.variant = card.variant:lower()
    if config.VARIANTS[card.variant] == nil then
      return nil, string.format("Card %d: unknown variant '%s'.", index, card.variant)
    end
  end
  if card.align ~= nil then
    card.align = card.align:lower()
    if not config.ALIGNS[card.align] then
      return nil, string.format("Card %d: 'align' must be left, center or right.", index)
    end
  end
  card.image_position = (card.image_position or "top"):lower()
  if not config.IMAGE_POSITIONS[card.image_position] then
    return nil, string.format("Card %d: 'image-position' must be top, bottom, left, right or overlay.", index)
  end
  if card.width ~= nil then
    card.width = utils.parse_length(card.width)
    if card.width == nil then
      return nil, string.format("Card %d: 'width' must be a length such as 18rem, 300px or 50%%.", index)
    end
  end

  card.id = utils.safe_id(card.id)
  card.classes = utils.class_tokens(card.class)
  if card.image ~= nil and card.image_alt == nil then card.image_alt = "" end
  if card.link ~= nil and card.link_text == nil then card.link_text = "Open" end

  if card.header == nil and card.title == nil and card.subtitle == nil and card.body == nil
    and card.footer == nil and card.image == nil then
    return nil, string.format("Card %d is empty. Provide at least one of header, title, subtitle, body, footer or image.", index)
  end

  return card, nil
end

--- Normalize every card in a list.
--- @param raw_cards table
--- @param defaults table
--- @return table|nil, string|nil
function M.normalize_all(raw_cards, defaults)
  local cards = {}
  for i = 1, #raw_cards do
    local card, err = M.normalize(raw_cards[i], i, defaults or {})
    if err then return nil, err end
    table.insert(cards, card)
  end
  if #cards == 0 then return nil, "No cards found." end
  return cards, nil
end

return M
