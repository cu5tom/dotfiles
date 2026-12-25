-- nvim-treesitter (main branch) bundles its queries under runtime/queries, but
-- only the plugin root lands on the runtimepath automatically — without this,
-- treesitter highlighting silently finds no queries for most languages.
vim.opt.runtimepath:prepend(vim.fn.stdpath("data") .. "/site/pack/core/opt/nvim-treesitter/runtime")

require("treesitter-context").setup()

require("nvim-treesitter-textobjects").setup({
	move = {
		set_jumps = true,
	},
	select = {
		lookahead = true,
		selection_modes = {
			["@parameter.outer"] = "v",
			["@function.outer"] = "V",
			["@class.outer"] = "V",
			["@conditional.outer"] = "V",
			["@loop.outer"] = "V",
		},
	},
})

local ts_select = require("nvim-treesitter-textobjects.select")

vim.keymap.set({ "x", "o" }, "aof", function()
	ts_select.select_textobject("@function.outer", "textobjects")
end)

vim.keymap.set({ "x", "o" }, "iof", function()
	ts_select.select_textobject("@function.inner", "textobjects")
end)

vim.keymap.set({ "x", "o" }, "aoc", function()
	ts_select.select_textobject("@class.outer", "textobjects")
end)

vim.keymap.set({ "x", "o" }, "ioc", function()
	ts_select.select_textobject("@class.inner", "textobjects")
end)

vim.keymap.set({ "x", "o" }, "aoi", function()
	ts_select.select_textobject("@conditional.outer", "textobjects")
end)

vim.keymap.set({ "x", "o" }, "ioi", function()
	ts_select.select_textobject("@conditional.inner", "textobjects")
end)

vim.keymap.set({ "x", "o" }, "aol", function()
	ts_select.select_textobject("@loop.outer", "textobjects")
end)

vim.keymap.set({ "x", "o" }, "iol", function()
	ts_select.select_textobject("@loop.inner", "textobjects")
end)

vim.keymap.set({ "x", "o" }, "aop", function()
	ts_select.select_textobject("@parameter.outer", "textobjects")
end)

vim.keymap.set({ "x", "o" }, "iop", function()
	ts_select.select_textobject("@parameter.inner", "textobjects")
end)

require("nvim-treesitter").install({
	"angular",
	"bash",
	"blade",
	"c",
	"comment",
	"cpp",
	"css",
	"csv",
	"dockerfile",
	"gitignore",
	"go",
	"graphql",
	"html",
	"htmldjango",
	"javascript",
	"jsdoc",
	"json",
	"lua",
	"make",
	"markdown",
	"markdown_inline",
	"php",
	"phpdoc",
	"python",
	"query",
	"regex",
	"scss",
	"sql",
	"toml",
	"tsx",
	"twig",
	"typescript",
	"vim",
	"vimdoc",
	"vue",
	"xml",
	"yaml",
})

-- .njk (nunjucks) files get filetype "html.jinja" (set in 40_lsp.lua).
-- get_lang() splits subfiletypes on the dot, so they would otherwise be
-- parsed with the plain "html" parser and {% %} / {{ }} left unhighlighted.
-- The twig grammar is an HTML+template hybrid whose tag syntax is nearly
-- identical to nunjucks, so register it for that filetype instead.
-- (htmldjango was rejected: its grammar errors on {%-%} whitespace control.)
vim.treesitter.language.register("twig", "html.jinja")

vim.api.nvim_create_autocmd("FileType", {
  pattern = "*",
	callback = function(args)
		vim.wo.foldlevel = 99
		vim.wo.foldexpr = "v:lua.vim.treesitter.foldexpr()"
		vim.wo.foldmethod = "expr"
		vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"

		local buf = args.buf
		local ft = vim.bo[buf].filetype

		local lang = vim.treesitter.language.get_lang(ft)
		if not lang then
		  return
		end

		local ok_add = pcall(vim.treesitter.language.add, lang)
		if not ok_add then
		  return
		end

		pcall(vim.treesitter.start, buf, lang)
	end,
})
