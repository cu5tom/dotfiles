local loader = require("mini-loader")

-- noice.nvim/nui.nvim are already added at startup in pack.lua; defer only the setup
loader.later(function()
	require("noice").setup({
		routes = {
			{
				filter = {
					event = "notify",
					find = "No information available",
				},
				opts = { skip = true },
			},
		},
		views = {
			mini = {
				position = {
					row = -2,
				},
			},
		},
	})
end)
