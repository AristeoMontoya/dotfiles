local versions = require("settings.versions")

-- Share of the heading's foreground color mixed into the Normal background
local HEADING_BG_ALPHA = 0.2

-- Same palette as the Obsidian headers snippet (.obsidian/snippets/headers.css)
local HEADING_COLORS = { "#c678dd", "#e5c07b", "#61afef", "#98c379", "#56b6c2", "#e06c75" }

local function set_heading_colors()
	for level, color in ipairs(HEADING_COLORS) do
		-- The plugin only uses its own group for the icon and sign; the text is treesitter's
		vim.api.nvim_set_hl(0, "RenderMarkdownH" .. level, { fg = color })
		vim.api.nvim_set_hl(0, "@markup.heading." .. level .. ".markdown", { fg = color, bold = true })
	end
	require("utils.color").set_tinted_backgrounds("RenderMarkdownH", #HEADING_COLORS, HEADING_BG_ALPHA)
end

return {
	"MeanderingProgrammer/render-markdown.nvim",
	commit = versions.render_markdown,
	ft = { "markdown", "codecompanion" },
	config = function(_, opts)
		require("render-markdown").setup(opts)
		-- The plugin defines its H<n> groups during setup, so override afterwards
		set_heading_colors()
		vim.api.nvim_create_autocmd("ColorScheme", { callback = set_heading_colors })
	end,
	opts = function()
		local hl_status, set_highlights = pcall(require, "utils.register_highlights")
		if not hl_status then
			return
		end

		set_highlights({
			{ group = "RenderMarkdownInlineHighlight", value = { fg = "#e5c07b", bold = true } },
			{ group = "@markup.link.label.markdown_inline", value = { link = "@function" } },
		})

		return {
			bullet = {
				icons = { "·" },
			},
			heading = {
				enabled = true,
				-- Additional modes to render headings.
				render_modes = false,
				-- Turn on / off atx heading rendering.
				atx = true,
				-- Turn on / off setext heading rendering.
				setext = true,
				-- Turn on / off sign column related rendering.
				sign = true,
				-- Replaces '#+' of 'atx_h._marker'.
				-- Output is evaluated depending on the type.
				-- | function | `value(context)`              |
				-- | string[] | `cycle(value, context.level)` |
				icons = { "󰲡 ", "󰲣 ", "󰲥 ", "󰲧 ", "󰲩 ", "󰲫 " },
				-- Determines how icons fill the available space.
				-- | eol     | '#'s are concealed and icon is placed at right most column   |
				-- | right   | '#'s are concealed and icon is appended to right side        |
				-- | inline  | '#'s are concealed and icon is inlined on left side          |
				-- | overlay | icon is left padded with spaces and overlayed hiding all '#' |
				position = "overlay",
				-- Added to the sign column if enabled.
				-- Output is evaluated by `cycle(value, context.level)`.
				signs = { "󰫎 " },
				-- Width of the heading background.
				-- | block | width of the heading text |
				-- | full  | full width of the window  |
				-- Can also be a list of the above values evaluated by `clamp(value, context.level)`.
				width = "full",
				-- Amount of margin to add to the left of headings.
				-- Margin available space is computed after accounting for padding.
				-- If a float < 1 is provided it is treated as a percentage of available window space.
				-- Can also be a list of numbers evaluated by `clamp(value, context.level)`.
				left_margin = 0,
				-- Amount of padding to add to the left of headings.
				-- Output is evaluated using the same logic as 'left_margin'.
				left_pad = 0,
				-- Amount of padding to add to the right of headings when width is 'block'.
				-- Output is evaluated using the same logic as 'left_margin'.
				right_pad = 0,
				-- Minimum width to use for headings when width is 'block'.
				-- Can also be a list of integers evaluated by `clamp(value, context.level)`.
				min_width = 0,
				-- Determines if a border is added above and below headings.
				-- Can also be a list of booleans evaluated by `clamp(value, context.level)`.
				border = false,
				-- Always use virtual lines for heading borders instead of attempting to use empty lines.
				border_virtual = false,
				-- Highlight the start of the border using the foreground highlight.
				border_prefix = false,
				-- Used above heading for border.
				above = "▄",
				-- Used below heading for border.
				below = "▀",
				-- Highlight for the heading icon and extends through the entire line.
				-- Output is evaluated by `clamp(value, context.level)`.
				backgrounds = {
					"RenderMarkdownH1Bg",
					"RenderMarkdownH2Bg",
					"RenderMarkdownH3Bg",
					"RenderMarkdownH4Bg",
					"RenderMarkdownH5Bg",
					"RenderMarkdownH6Bg",
				},
				-- Highlight for the heading and sign icons.
				-- Output is evaluated using the same logic as 'backgrounds'.
				foregrounds = {
					"RenderMarkdownH1",
					"RenderMarkdownH2",
					"RenderMarkdownH3",
					"RenderMarkdownH4",
					"RenderMarkdownH5",
					"RenderMarkdownH6",
				},
				-- Define custom heading patterns which allow you to override various properties based on
				-- the contents of a heading.
				-- The key is for healthcheck and to allow users to change its values, value type below.
				-- | pattern    | matched against the heading text @see :h lua-patterns |
				-- | icon       | optional override for the icon                        |
				-- | background | optional override for the background                  |
				-- | foreground | optional override for the foreground                  |
				custom = {},
			},
			pipe_table = {
				-- Fit wide tables to the window by wrapping individual cells.
				wrap = true,
			},
		}
	end,
}
