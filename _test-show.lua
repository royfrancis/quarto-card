--- Test-only shortcode: show the YAML and the shortcode call as code blocks, then render the call.
--- Usage: {{< show id >}}, where id names an entry in the calls file (`test-calls` metadata,
--- default _test-calls.txt). The YAML shown is the literal block for the card set in the
--- cards file (`test-cards` metadata, default _test-cards.yml).

local function read_lines(path)
  local f = io.open(path, "r")
  if f == nil then return nil end
  local lines = {}
  for line in f:lines() do lines[#lines + 1] = line end
  f:close()
  return lines
end

local function doc_dir()
  return (quarto.doc.input_file or ""):match("^(.*)/") or "."
end

--- Find the call text for an id in the calls file.
local function find_call(lines, id)
  for i, line in ipairs(lines) do
    if line == "# " .. id then
      local call = {}
      for j = i + 1, #lines do
        if lines[j] == "" or lines[j]:sub(1, 2) == "# " then break end
        call[#call + 1] = lines[j]
      end
      return table.concat(call, "\n")
    end
  end
  return nil
end

--- Find the literal YAML block of a card set label in the cards file.
local function find_yaml(lines, label)
  for i, line in ipairs(lines) do
    if line:match("^  %- " .. label:gsub("%-", "%%-") .. ":%s*$") then
      local block = { "card:", line }
      for j = i + 1, #lines do
        if lines[j]:match("^  %- %S") then break end
        block[#block + 1] = lines[j]
      end
      while block[#block]:match("^%s*$") do block[#block] = nil end
      return table.concat(block, "\n")
    end
  end
  return nil
end

--- Escape shortcodes so Quarto shows them literally instead of running them.
local function escape_shortcodes(text)
  return (text:gsub("{{<", "{{{<"):gsub(">}}", ">}}}"))
end

local function meta_string(meta, key, default)
  if meta[key] == nil then return default end
  return pandoc.utils.stringify(meta[key])
end

return {
  show = function(args, kwargs, meta)
    local id = pandoc.utils.stringify(args[1])
    local dir = doc_dir()
    local calls = read_lines(dir .. "/" .. meta_string(meta, "test-calls", "_test-calls.txt"))
    local cards = read_lines(dir .. "/" .. meta_string(meta, "test-cards", "_test-cards.yml"))
    local call = calls and find_call(calls, id)
    if call == nil then
      return pandoc.Para({ pandoc.Strong({ pandoc.Str("show: no call found for '" .. id .. "'") }) })
    end

    local out = pandoc.Blocks({})
    local label = call:match("{{<%s*card%s+([%w%-_]+)[%s>]")
    local yaml = label and cards and find_yaml(cards, label)
    if yaml then out:insert(pandoc.CodeBlock(escape_shortcodes(yaml), pandoc.Attr("", { "yaml" }))) end
    out:insert(pandoc.CodeBlock(escape_shortcodes(call), pandoc.Attr("", { "markdown" })))
    out:extend(quarto.utils.string_to_blocks(call))
    return out
  end,
}
