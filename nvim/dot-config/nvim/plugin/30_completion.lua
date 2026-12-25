local localAi = require("local-ai")
localAi.setup({
  apiKeyEnv = "STRATA_API_KEY",
  apiBaseUrl = "http://ai.local:47832/v1",
})

--- True when (row, col) is inside a <?php ... ?> or <?= ... ?> region, i.e.
--- PHP code rather than embedded HTML. Used by the lsp completion provider
--- below to suppress emmet-ls junk in PHP code.
--- @param bufnr number
--- @param row number 1-based line (nvim_win_get_cursor)
--- @param col number 0-based column (nvim_win_get_cursor)
local function in_php_region(bufnr, row, col)
	local in_php = false
	for i = 0, row - 1 do
		local text = vim.api.nvim_buf_get_lines(bufnr, i, i + 1, false)[1] or ""
		if i == row - 1 then
			text = text:sub(1, col) -- only scan the part up to the cursor
		end
		local pos = 1
		while pos <= #text do
			-- next opening tag and next closing tag at or after pos
			local p1 = text:find("<?php", pos, true)
			local p2 = text:find("<?=", pos, true)
			local open, open_len
			if p1 and (not p2 or p1 <= p2) then
				open, open_len = p1, 5
			elseif p2 then
				open, open_len = p2, 3
			end
			local close = text:find("?>", pos, true)
			if not open and not close then
				break
			end
			if close and (not open or close < open) then
				in_php = false
				pos = close + 2
			else
				in_php = true
				pos = open + open_len
			end
		end
	end
	return in_php
end

require("blink.cmp").setup({
	keymap = {
		preset = "none",
		["<C-y>"] = { "show", "show_documentation", "hide_documentation", "fallback" },
		["<C-e>"] = { "hide", "fallback" },
		["<C-Space>"] = { "select_and_accept", "fallback" },
		["<C-p>"] = { "select_prev", "fallback" },
		["<C-n>"] = { "select_next", "fallback" },
		["<C-b>"] = { "scroll_documentation_up", "fallback" },
		["<C-f>"] = { "scroll_documentation_down", "fallback" },
		["<C-l>"] = { "snippet_forward", "fallback" },
		["<C-h>"] = { "snippet_backward", "fallback" },
		["<C-k>"] = { "show_signature", "hide_signature", "fallback" },
		-- manual AI completion, mirroring minuet's make_blink_map but
		-- only while the AI server is reachable
		["<M-y>"] = {
			function(cmp)
				if localAi.isAvailable() then
					return cmp.show({ providers = { "minuet" } })
				end
			end,
		},
	},
	completion = {
		list = {
			selection = {
				preselect = function()
					return require("blink.cmp").snippet_active({ direction = 1 })
				end,
				auto_insert = false,
			},
			max_items = 50,
		},
		accept = { auto_brackets = { enabled = true } },
		keyword = { range = "full" },
		trigger = {
			show_in_snippet = true,
			show_on_trigger_character = true,
			prefetch_on_insert = false,
		},
		documentation = {
			auto_show = true,
			auto_show_delay_ms = 500,
			update_delay_ms = 100,
			treesitter_highlighting = true,
			window = {
				winblend = 0,
				winhighlight = "Normal:BlinkCmpDoc,FloatBorder:BlinkCmpDocBorder,EndOfBuffer:BlinkCmpDoc",
				direction_priority = {
					menu_north = { "e", "w", "n", "s" },
					menu_south = { "e", "w", "s", "n" },
				},
			},
		},
		ghost_text = {
			enabled = true,
		},
		menu = {
			auto_show = true,
			draw = {
				treesitter = { "lsp" },
				columns = {
					{ "kind_icon" },
					{ "label", "label_description", gap = 1 },
					{ "source_id" },
				},
				components = {
					kind_icon = {
						text = function(ctx)
							local kind_icon, _, _ = require("mini.icons").get("lsp", ctx.kind)
							return kind_icon
						end,
						highlight = function(ctx)
							local _, hl, _ = require("mini.icons").get("lsp", ctx.kind)
							return hl
						end,
					},
					kind = {
						highlight = function(ctx)
							local _, hl, _ = require("mini.icons").get("lsp", ctx.kind)
							return hl
						end,
					},
				},
			},
		},
	},
	fuzzy = {
		sorts = {
			"exact",
			"score",
			"sort_text",
		},
		implementation = "prefer_rust_with_warning",
	},
	sources = {
		default = {
			"lsp",
			"npm",
			"snippets",
			"minuet",
			"buffer",
			"path",
		},
		providers = {
			npm = {
				name = "npm",
				module = "blink-cmp-npm",
				async = true,
				score_offset = 100,
			},
			lsp = {
			  -- min_keyword_length = 1,
			  score_offset = 300,
			  -- emmet-ls knows nothing about PHP: inside <?php ?> regions it
			  -- treats word fragments as abbreviations ($obj->prop becomes
			  -- <1obj->...>, Foo() becomes <Foo>). Drop its items when the
			  -- cursor is in PHP code; keep them in the HTML parts of
			  -- .php/.phtml templates.
			  transform_items = function(ctx, items)
			    if vim.bo[ctx.bufnr].filetype ~= "php" then
			      return items
			    end
			    if not in_php_region(ctx.bufnr, ctx.cursor[1], ctx.cursor[2]) then
			      return items
			    end
			    return vim.tbl_filter(function(item)
			      return item.client_name ~= "emmet_ls"
			    end, items)
			  end,
			},
			path = {
			  -- only show file paths after a few chars, and never above LSP/snippet items
			  min_keyword_length = 4,
			  score_offset = -100,
			  opts = {
			    get_cwd = function()
			      return vim.fn.getcwd()
			    end
			  }
			},
			buffer = {
			  -- words from other buffers are fallback noise: require more input, rank below LSP
			  min_keyword_length = 4,
			  score_offset = -100,
			},
			snippets = {
			  -- min_keyword_length = 4,
			  -- score_offset = 100,
			},
			minuet = {
			  name = "minuet",
			  module = "minuet.blink",
			  -- keep AI completions out of the source list entirely while the
			  -- server is unreachable
			  enabled = localAi.isAvailable,
			  async = true,
			  timeout_ms = 3000,
			  score_offset = 50,
			}
		}
	},
	snippets = {
	  preset = "luasnip"
	},
	term = {
		enabled = true,
		keymap = { preset = "inherit" },
		completion = {
			menu = { auto_show = true },
		},
	},
	cmdline = {
		enabled = true,
		keymap = { preset = "inherit" },
		completion = {
			menu = { auto_show = true },
		},
		sources = function()
			local type = vim.fn.getcmdtype()
			local res = {}

			if type == "/" or type == "?" then
				res = { "buffer" }
			end

			if type == ":" or type == "@" then
				res = { "cmdline", "buffer" }
			end

			return res
		end,
	},
	signature = {
		enabled = true,
		-- trigger = {
		-- 	enabled = true,
		-- 	show_on_keyword = false,
		-- 	blocked_retrigger_characters = {},
		-- 	blocked_trigger_characters = {},
		-- 	show_on_insert = false,
		-- 	show_on_trigger_character = false,
		-- },
		window = {
			direction_priority = { "n", "s" },
			show_documentation = false,
			treesitter_highlighting = true,
		},
	},
})

require("luasnip.loaders.from_vscode").lazy_load()

require("minuet").setup({
  provider = "openai",
  n_completions = 1,
  context_window = 2048,
  provider_options = {
    openai = {
      api_key = localAi.apiKeyEnv,
      name = "Strata",
      end_point = (localAi.apiBaseUrl or "") .. "/chat/completions",
      model = localAi.model,
      optional = {
        max_tokens = 1024,
        top_p = 0.9,
        chat_template_kwargs = { enable_thinking = false },
      }
    }
  },
})

localAi.onModelChange(function(model)
  require("minuet").config.provider_options.openai.model = model
end)
