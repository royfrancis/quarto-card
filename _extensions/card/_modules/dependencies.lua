--- Dependency registration for card styles.
--- @module card._modules.dependencies

local M = {}
local html_added = false

--- Register the card stylesheet exactly once per document render.
--- @return nil
function M.add_html_once()
  if html_added then return end
  html_added = true
  quarto.doc.add_html_dependency({
    name = "quarto-card",
    version = "1.1.0",
    stylesheets = { "card.css" },
  })
end

return M
