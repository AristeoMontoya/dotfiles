return {
	dir = vim.env.VIMRUNTIME, -- built-in feature, no plugin to install
	name = "ui2",
	opts = function()
		-- 0.13 removed msg.cmd.height and msg.msg.timeout (now 'messagesopt' items) and
		-- errors if they are set, while 0.12 rejects those 'messagesopt' items.
		local legacy = vim.fn.has("nvim-0.13") == 0

		if not legacy then
			vim.o.messagesopt = "hit-enter,history:500,progress:c,maxheight:50,timeout:4000"
		end

		return {
			enable = true, -- Whether to enable or disable the UI.
			msg = { -- Options related to the message module.
				---@type string|table<string, 'cmd'|'msg'|'pager'> Default message target
				---or table mapping |ui-messages| kinds, triggers and IDs to a target.
				---Table keys are are matched as a Lua pattern to the message ID. 'default'
				---mapping applies to any omitted kind: { default = 'cmd', progress = 'msg' }.
				targets = "msg",
				cmd = { -- Options related to messages in the cmdline window.
					-- Maximum height (rows if >=1, or % of 'lines' if <1) of messages expanded
					-- beyond 'cmdheight'; 0.999 for full height.
					height = legacy and 0.5 or nil,
				},
				dialog = { -- Options related to dialog window.
					height = 0.5, -- Maximum height.
				},
				msg = { -- Options related to msg window.
					height = 0.5, -- Maximum height.
					-- Time a message is visible in the message window.
					timeout = legacy and 4000 or nil,
				},
				pager = { -- Options related to message window.
					height = 0.999, -- Maximum height.
				},
			},
		}
	end,
	config = function(_, opts)
		require("vim._core.ui2").enable(opts)
	end,
}
