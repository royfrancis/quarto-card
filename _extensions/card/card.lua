--- @module card
--- @license MIT
--- @author Roy Francis
--- Quarto shortcode extension entrypoint for Bootstrap-style cards.

local utils = require('./_modules/utils')
local config = require('./_modules/config')
local items = require('./_modules/items')
local render = require('./_modules/render')

--- Resolve the set label, or nil when cards are defined inline.
--- @param args table
--- @param kwargs table
--- @return string|nil, string|nil label, error
local function resolve_label(args, kwargs)
  local label = utils.get_kwarg(kwargs, "label")
  if label ~= "" and #args > 0 then
    return nil, "Use either a positional argument or the 'label' kwarg, not both."
  end
  if #args > 1 then
    return nil, "Only one positional argument (the card set label) is allowed."
  end
  if label == "" and #args == 1 then
    label = pandoc.utils.stringify(args[1])
  end
  if label ~= "" and not utils.is_valid_label(label) then
    return nil, string.format("'%s': Label contains invalid characters. Only letters, numbers, dashes (-) and underscores (_) are allowed.", label)
  end
  return label ~= "" and label or nil, nil
end

--- Render the card shortcode.
--- @param args table
--- @param kwargs table
--- @param meta table
--- @param raw_args any
--- @param context string
--- @return pandoc.Blocks|pandoc.RawBlock|pandoc.Null
local function render_card(args, kwargs, meta, raw_args, context)
  local format = render.detect_format()

  local ok, result = pcall(function()
    local label, label_err = resolve_label(args, kwargs)
    if label_err then return { error = label_err } end

    local raw_cards, set_meta, err, single
    if label then
      raw_cards, set_meta, err = items.from_meta(meta, label)
    else
      raw_cards, set_meta, err, single = items.from_kwargs(kwargs)
    end
    if err then return { error = err } end

    -- With one inline card, width/id/class describe the card, not the set around it.
    local set_kwargs = kwargs
    if single then
      set_kwargs = {}
      for k, v in pairs(kwargs) do
        if k ~= "width" and k ~= "id" and k ~= "class" then set_kwargs[k] = v end
      end
    end

    local set, set_err = config.build_set(set_kwargs, set_meta)
    if set_err then return { error = set_err } end

    local cards, cards_err = items.normalize_all(raw_cards, set.card_defaults)
    if cards_err then return { error = cards_err } end

    return { blocks = render.set(format, cards, set) }
  end)

  if not ok then
    return render.error(format, tostring(result))
  end
  if result.error then
    return render.error(format, result.error)
  end
  return result.blocks
end

return {
  ["card"] = render_card,
}
