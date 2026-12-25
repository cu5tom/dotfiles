require("mason").setup({})

require("mason-lspconfig").setup({})

require("mason-tool-installer").setup({
	ensure_installed = {
		-- "angularls",
		"clangd",
		-- "cssls",
		-- "css_variables",
		"djlint",
		"emmet_ls",
		"html",
		"jinja_lsp",
		"jsonls",
		"lua_ls",
		"oxfmt",
		"oxlint",
		"phpactor",
		"php-cs-fixer",
		"somesass_ls",
		"stylua",
		"taplo",
		"ts_ls",
		-- "tsgo",
		"vue_ls",
		-- "wc_ls",
	},
})

require("workspace-diagnostics").setup()

vim.keymap.set("n", "gd", vim.lsp.buf.definition)

local capabilities = vim.lsp.protocol.make_client_capabilities()
capabilities = require("blink.cmp").get_lsp_capabilities(capabilities)

vim.lsp.config("*", {
	capabilities = capabilities,
	-- on_attach = function(c, bufnr)
	-- 	local client = vim.lsp.get_client_by_id(c.id)
	-- 	if client then
	-- 		if client:supports_method("workspace/diagnostic", bufnr) then
	-- 			vim.lsp.buf.workspace_diagnostics({ client_id = client.id })
	-- 		else
	-- 			require("workspace-diagnostics").populate_workspace_diagnostics(client, bufnr)
	-- 		end
	-- 	end
	-- end,
})

vim.lsp.document_color.enable(true, nil, { style = "virtual" })

vim.lsp.config("jinja_lsp", {
	filetypes = { "nunjucks", "njk", "jinja", "html.jinja" },
	root_markers = { "package.json", ".git" },
	-- jinja-lsp gates completion on the file extension: it only recognizes
	-- html/jinja/j2 by default, so .njk files get no completions.
	-- initializationOptions are merged (appended) into the default extension list.
	init_options = {
		template_extensions = { "njk" },
	},
})

-- nvim assigns .njk files the filetype "html.jinja" and .php/.phtml files the
-- filetype "php"; add both to the HTML-ish servers so emmet abbreviations and
-- html tag/attribute completion work there too.
-- NOTE: vim.lsp.config() REPLACES arrays, so the full emmet_ls default list
-- from nvim-lspconfig must be repeated here.
vim.lsp.config("emmet_ls", {
	filetypes = {
		"astro",
		"css",
		"eruby",
		"html",
		"htmlangular",
		"htmldjango",
		"html.jinja",
		"javascriptreact",
		"less",
		"php",
		"pug",
		"sass",
		"scss",
		"svelte",
		"templ",
		"typescriptreact",
		"vue",
	},
})

-- html-lsp stays silent inside <?php ?> regions (verified: 0 items, 0
-- diagnostics) while completing tags/attributes in the HTML parts.
vim.lsp.config("html", {
	filetypes = { "html", "html.jinja", "php" },
})

vim.lsp.config("jsonls", {
	settings = {
		json = {
			schemas = require("schemastore").json.schemas(),
			validate = { enable = true },
		},
	},
})

-- package-version-server (zed): hover latest versions + completion in package.json.
-- Not in mason; binary installed by setup.sh into ~/.local/bin.
if vim.fn.executable("package-version-server") == 1 then
	vim.lsp.config("package_version_server", {
		cmd = { "package-version-server" },
		filetypes = { "json" },
		root_markers = { "package.json" },
	})
	vim.lsp.enable("package_version_server")
end

vim.lsp.config("lua_ls", {
	settings = {
		Lua = {
			diagnostics = {
				-- Snacks is set via _G.Snacks by snacks.nvim at runtime
				globals = { "vim", "Snacks" },
			},
			telemetry = { enable = false },
			runtime = {
				version = "LuaJIT",
				path = {
					"?.lua",
					"?/init.lua",
				},
			},
			workspace = {
				-- checkThirdParty = false,
				library = {
					[vim.fn.expand("$VIMRUNTIME/lua")] = true,
					-- [vim.fn.stdpath("config") .. "/lua"] = false,
					-- snacks.nvim annotates its module table as ---@class Snacks
					[vim.fn.stdpath("data") .. "/site/pack/core/opt/snacks.nvim/lua"] = true,
				},
			},
		},
	},
})

vim.lsp.config("oxlint", {})

vim.lsp.config("taplo", {
	settings = {
		taplo = {
			schema = {
				associations = {
					[".*sesh\\.toml$"] = "https://github.com/joshmedeski/sesh/raw/main/sesh.schema.json",
					[".*flavor\\.toml$"] = "https://yazi-rs.github.io/schemas/theme.json",
				},
			},
		},
	},
})

vim.lsp.config("ts_ls", {
	init_options = {
		hostInfo = "neovim",
		plugins = {
			{
				name = "@vue/typescript-plugin",
				location = vim.fn.stdpath("data")
					.. "/mason/packages/vue-language-server/node_modules/@vue/language-server",
				languages = { "vue" },
			},
		},
	},
	filetypes = {
		"javascript",
		"javascriptreact",
		"javascript.jsx",
		"typescript",
		"typescriptreact",
		"vue",
	},
	settings = {
		typescript = {
			tsserver = {
				useSyntaxServer = false,
				experimental = {
					enableProjectDiagnostics = true,
				},
			},
			inlayHints = {
				includeInlayParameterNameHints = "all",
				includeInlayParameterNameWhenArgumentMatchesName = true,
				includeInlayFunctionParameterTypeHints = true,
				includeInlayVariableTypeHints = true,
				includeInlayVariableTypeHintsWhenTypeMatchesName = true,
				includeInlayPropertyDeclarationTypeHints = true,
				includeInlayFunctionLikeReturnTypeHints = true,
				includeInlayEnumMemberValueHints = true,
			},
		},
	},
})

-- vim.lsp.config("tsgo", {
--   filetypes = {
-- 		"javascript",
-- 		"javascriptreact",
-- 		"typescript",
-- 		"typescriptreact",
--   },
-- })

-- nvim-lspconfig auto-enables every lsp/ config by default (nvim >= 0.11); its
-- lwc_ls config attaches to html/javascript, but the binary is a lazy.nvim-era
-- leftover that crashes during initialize ("Cannot read properties of null").
vim.lsp.enable("lwc_ls", false)

-- vim.api.nvim_create_autocmd("LspAttach", {
--   group = vim.api.nvim_create_augroup("LspAttachConfig", { clear = true }),
--   callback = function (event)
--     local client = vim.lsp.get_client_by_id(event.data.client_id)
--     if not client then
--       return
--     end
--
--     local bufnr = event.buf
--
--     local opts = { noremap = true, silent = true, buffer = bufnr }
--
--     vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, opts)
--     vim.keymap.set("n", "<leader>cd", function ()
--       vim.cmd("vsplit")
--       vim.lsp.buf.definition()
--     end, opts)
--     vim.keymap.set("n", "<leader>ci", vim.lsp.buf.implementation, opts)
--     vim.keymap.set("n", "<leader>cr", vim.lsp.buf.rename, opts)
--     vim.keymap.set("n", "<leader>cR", vim.lsp.buf.references, opts)
--
--     if client:supports_method("textDocument/codeAction", bufnr) then
--       vim.keymap.set("n", "<leader>coi", function ()
--         vim.lsp.buf.code_action({
--           context = { only = { "source.organizeImports" }, diagnostics = {}},
--           apply = true,
--         })
--
--         vim.defer_fn(function ()
--           vim.lsp.buf.format({ bufnr = bufnr })
--         end, 50)
--       end)
--     end
--   end
-- })

vim.filetype.add({
	extension = {
		njk = "html.jinja",
	},
})
