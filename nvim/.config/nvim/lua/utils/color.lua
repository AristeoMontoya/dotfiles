local M = {}

--- Mixes two colors channel by channel.
---@param fg integer 0xRRGGBB color
---@param bg integer 0xRRGGBB color
---@param alpha number Share of `fg` in the result, 0 to 1
---@return integer
function M.blend(fg, bg, alpha)
	local mixed = 0
	for _, shift in ipairs({ 16, 8, 0 }) do
		local f = bit.band(bit.rshift(fg, shift), 0xff)
		local b = bit.band(bit.rshift(bg, shift), 0xff)
		mixed = mixed + bit.lshift(math.floor(f * alpha + b * (1 - alpha) + 0.5), shift)
	end
	return mixed
end

--- Sets `<prefix><level>Bg` groups to `alpha` of the `<prefix><level>`
--- foreground over the Normal background.
---@param prefix string Highlight group prefix, e.g. "RenderMarkdownH"
---@param levels integer
---@param alpha number
function M.set_tinted_backgrounds(prefix, levels, alpha)
	-- Fallback is onedark's base00 for a transparent Normal
	local normal_bg = vim.api.nvim_get_hl(0, { name = "Normal" }).bg or 0x282c34
	for level = 1, levels do
		local fg = vim.api.nvim_get_hl(0, { name = prefix .. level, link = false }).fg
		if fg then
			vim.api.nvim_set_hl(0, prefix .. level .. "Bg", { bg = M.blend(fg, normal_bg, alpha) })
		end
	end
end

return M
