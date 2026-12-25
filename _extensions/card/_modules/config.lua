--- Set level option resolution and shared constants.
--- @module card._modules.config

local utils = require('./utils')

local M = {}

--- Bootstrap compatible variants. `fill` is the accent color, `text` the readable color on top of it,
--- and `tint` a light background used where fills cannot be applied (Word).
M.VARIANTS = {
  primary   = { fill = "#0d6efd", text = "#ffffff", tint = "#cfe2ff" },
  secondary = { fill = "#6c757d", text = "#ffffff", tint = "#e2e3e5" },
  success   = { fill = "#198754", text = "#ffffff", tint = "#d1e7dd" },
  danger    = { fill = "#dc3545", text = "#ffffff", tint = "#f8d7da" },
  warning   = { fill = "#ffc107", text = "#212529", tint = "#fff3cd" },
  info      = { fill = "#0dcaf0", text = "#212529", tint = "#cff4fc" },
  light     = { fill = "#f8f9fa", text = "#212529", tint = "#f8f9fa" },
  dark      = { fill = "#212529", text = "#ffffff", tint = "#d3d3d4" },
}

M.IMAGE_POSITIONS = { top = true, bottom = true, left = true, right = true, overlay = true }
M.ALIGNS = { left = true, center = true, right = true }
M.LAYOUTS = { grid = true, stack = true }

M.DEFAULTS = {
  columns = 3,
  min_width = "16rem",
  gap = "1rem",
  layout = "grid",
  equal_height = true,
}

--- Read a set option, preferring shortcode kwargs over metadata.
--- Keys are looked up with hyphens, underscores and camelCase spellings.
--- @param key string hyphenated option name, e.g. "min-width"
--- @param kwargs table
--- @param set_meta table|nil
--- @return any|nil
local function read_option(key, kwargs, set_meta)
  local variants = { key, key:gsub("%-", "_"), (key:gsub("%-(%a)", function(c) return c:upper() end)) }
  for _, k in ipairs(variants) do
    local v = utils.get_kwarg(kwargs, k)
    if v ~= "" then return v end
  end
  if set_meta ~= nil then
    for _, k in ipairs(variants) do
      if set_meta[k] ~= nil then return set_meta[k] end
    end
  end
  return nil
end

--- Resolve and validate set level options.
--- @param kwargs table
--- @param set_meta table|nil options map from metadata (`cards:` sibling keys)
--- @return table|nil, string|nil config, error
function M.build_set(kwargs, set_meta)
  local cfg = {}

  local columns = read_option("columns", kwargs, set_meta)
  if columns ~= nil then
    local n = tonumber(utils.to_string(columns))
    if n == nil or n < 1 or n > 12 or n ~= math.floor(n) then
      return nil, "'columns' must be a whole number between 1 and 12."
    end
    cfg.columns = n
  else
    cfg.columns = M.DEFAULTS.columns
  end

  for _, key in ipairs({ "min-width", "gap", "width" }) do
    local raw = read_option(key, kwargs, set_meta)
    local field = key:gsub("%-", "_")
    if raw ~= nil then
      local len = utils.parse_length(raw)
      if len == nil then
        return nil, string.format("'%s' must be a length such as 16rem, 300px or 50%%.", key)
      end
      cfg[field] = len
    else
      cfg[field] = M.DEFAULTS[field] and utils.parse_length(M.DEFAULTS[field]) or nil
    end
  end

  local layout = read_option("layout", kwargs, set_meta)
  if layout ~= nil then
    layout = utils.to_string(layout):lower()
    if not M.LAYOUTS[layout] then
      return nil, "'layout' must be 'grid' or 'stack'."
    end
    cfg.layout = layout
  else
    cfg.layout = M.DEFAULTS.layout
  end

  local equal_height = read_option("equal-height", kwargs, set_meta)
  if equal_height ~= nil then
    local b = utils.parse_bool(equal_height)
    if b == nil then return nil, "'equal-height' must be true or false." end
    cfg.equal_height = b
  else
    cfg.equal_height = M.DEFAULTS.equal_height
  end

  -- Defaults applied to cards that do not set their own value.
  cfg.card_defaults = {}
  for _, key in ipairs({ "variant", "align", "outline", "image-position" }) do
    local raw = read_option(key, kwargs, set_meta)
    if raw ~= nil then cfg.card_defaults[key] = raw end
  end

  cfg.id = utils.safe_id(read_option("id", kwargs, set_meta))
  cfg.classes = utils.class_tokens(read_option("class", kwargs, set_meta))

  return cfg, nil
end

return M
