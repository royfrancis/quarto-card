--- Plain rendering for formats without dedicated card support (pdf, gfm, ...).
--- @module card._modules.render_fallback

local utils = require('./utils')

local M = {}

--- Render a set of cards as stacked blocks.
--- @param cards table
--- @param set table
--- @return pandoc.Blocks
function M.set(cards, set)
  local out = pandoc.Blocks({})
  for i, card in ipairs(cards) do
    if card.header then out:extend(utils.as_paragraphs(utils.make_bold(card.header))) end
    if card.image then out:insert(utils.image_block(card)) end
    if card.title then out:extend(utils.as_paragraphs(utils.make_bold(card.title))) end
    if card.subtitle then out:extend(utils.as_paragraphs(utils.make_emph(card.subtitle))) end
    if card.body then out:extend(utils.as_paragraphs(card.body)) end
    if card.link then
      out:insert(pandoc.Plain({ pandoc.Link({ pandoc.Str(card.link_text) }, card.link) }))
    end
    if card.footer then out:extend(utils.as_paragraphs(utils.make_emph(card.footer))) end
    if i < #cards then out:insert(pandoc.HorizontalRule()) end
  end
  return out
end

--- Render an error message.
--- @param msg string
--- @return pandoc.Strong
function M.error(msg)
  return pandoc.Plain({ pandoc.Strong({ pandoc.Str("Card Error: " .. msg) }) })
end

return M
