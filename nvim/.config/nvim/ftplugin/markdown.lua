-- markdown conventions
vim.opt_local.wrap = true
vim.opt_local.linebreak = true
vim.opt_local.number = false
vim.opt_local.relativenumber = false

-- Move by screen line so wrapped lines are walked one visual row at a time
vim.keymap.set({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", { buffer = true, expr = true })
vim.keymap.set({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", { buffer = true, expr = true })

-- Indent wrapped list items and quotes to the text after the marker ("- ", "1. ", "> ", "> > ")
-- formatlistpat is set in after/ftplugin/markdown.lua, the runtime ftplugin overrides it
vim.opt_local.breakindent = true
vim.opt_local.breakindentopt = "list:-1"

-- Required for obsidian rendering
vim.opt_local.conceallevel = 2

-- Highlights. They are global, so this is idempotent across markdown buffers; the
-- ColorScheme autocmd restores them when a theme reload wipes them.
-- Share of the heading's foreground color mixed into the Normal background
local HEADING_BG_ALPHA = 0.2
-- Same palette as the Obsidian headers snippet (.obsidian/snippets/headers.css)
local HEADING_COLORS = { "#c678dd", "#e5c07b", "#61afef", "#98c379", "#56b6c2", "#e06c75" }

local function set_colors()
	local set_hl = vim.api.nvim_set_hl

	set_hl(0, "RenderMarkdownInlineHighlight", { fg = "#e5c07b", bold = true })
	-- Darker than the default (ColorColumn); inline code and code borders link to this group
	set_hl(0, "RenderMarkdownCode", { bg = "#23272e" })

	for level, color in ipairs(HEADING_COLORS) do
		-- render-markdown only uses its own group for the icon and sign; the text is treesitter's
		set_hl(0, "RenderMarkdownH" .. level, { fg = color })
		set_hl(0, "@markup.heading." .. level .. ".markdown", { fg = color, bold = true })
	end
	require("utils.color").set_tinted_backgrounds("RenderMarkdownH", #HEADING_COLORS, HEADING_BG_ALPHA)
end

set_colors()
vim.api.nvim_create_autocmd("ColorScheme", {
	group = vim.api.nvim_create_augroup("MarkdownHighlights", { clear = true }),
	callback = set_colors,
})
