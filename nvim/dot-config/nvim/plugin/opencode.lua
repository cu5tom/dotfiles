vim.pack.add({
	{ src = "https://github.com/nickvandyke/opencode.nvim" },
})

local opencode_cmd = "opencode"

local snacks_terminal_opts = {
  win = {
    position = "right",
    enter = false
  }
}

vim.g.opencode_opts = {
  server = {
    start = function ()
      require("snacks.terminal").open(opencode_cmd, snacks_terminal_opts)
    end
  }
}

vim.keymap.set({ "n", "t" }, "<M-t>", function ()
  require("snacks.terminal").toggle(opencode_cmd, snacks_terminal_opts)
end)

-- Pinned opencode.nvim has no ask()/select(): mentions go through mention().
-- <M-a> mentions the visual selection, or the current line in normal mode.
vim.keymap.set({ "n", "x" }, "<M-a>", function ()
  local path = vim.api.nvim_buf_get_name(0)
  if vim.fn.mode():find("[vV\022]") then
    local from = math.min(vim.fn.line("v"), vim.fn.line("."))
    local to = math.max(vim.fn.line("v"), vim.fn.line("."))
    require("opencode").mention(path, from, to)
  else
    local line = vim.api.nvim_win_get_cursor(0)[1]
    require("opencode").mention(path, line, line)
  end
end, { desc = "Mention selection/line to OpenCode" })

-- <M-x> mentions the whole file.
vim.keymap.set({ "n", "x" }, "<M-x>", function ()
  require("opencode").mention(vim.api.nvim_buf_get_name(0))
end, { desc = "Mention file to OpenCode" })

vim.keymap.set({ "n", "x" }, "go", function ()
  return require("opencode").operator()
end, { expr = true, desc = "Mention motion to OpenCode" })

vim.keymap.set({ "n" }, "goo", function ()
  return require("opencode").operator() .. "_"
end, { expr = true, desc = "Mention line to OpenCode" })
