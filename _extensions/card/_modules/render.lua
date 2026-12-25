--- Format detection and dispatch to the per-format renderers.
--- @module card._modules.render

local deps = require('./dependencies')
local html = require('./render_html')
local typst = require('./render_typst')
local docx = require('./render_docx')
local fallback = require('./render_fallback')

local M = {}

local RENDERERS = { html = html, revealjs = html, typst = typst, docx = docx, fallback = fallback }

--- Determine the output format and register dependencies.
--- @return string "html"|"revealjs"|"typst"|"docx"|"fallback"
function M.detect_format()
  if quarto.doc.is_format("revealjs") then
    deps.add_html_once()
    return "revealjs"
  end
  if quarto.doc.is_format("html:js") then
    deps.add_html_once()
    return "html"
  end
  if quarto.doc.is_format("typst") then return "typst" end
  if quarto.doc.is_format("docx") then return "docx" end
  return "fallback"
end

--- Render a set of cards for a format.
--- @param format string
--- @param cards table
--- @param set table
--- @return pandoc.Blocks
function M.set(format, cards, set)
  return RENDERERS[format].set(cards, set)
end

--- Render an error in a format.
--- @param format string
--- @param msg string
--- @return pandoc.Block
function M.error(format, msg)
  return RENDERERS[format].error(msg)
end

return M
