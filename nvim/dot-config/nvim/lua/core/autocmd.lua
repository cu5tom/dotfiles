vim.api.nvim_create_autocmd("TextYankPost", {
	callback = function()
		vim.hl.hl_op()
	end,
})

-- open help in vertical split
vim.api.nvim_create_autocmd("FileType", {
	pattern = "help",
	command = "wincmd L",
})

-- no auto comments on new line
vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("no_auto_comment", {}),
	callback = function()
		vim.opt_local.formatoptions:remove({ "c", "r", "o" })
	end,
})

-- restore cursor to file position in previous editing session
vim.api.nvim_create_autocmd("BufReadPost", {
	group = vim.api.nvim_create_augroup("restore_cursor", { clear = true }),
	callback = function(args)
		-- only restore when the buffer is actually displayed; otherwise setting
		-- the cursor on window 0 would move it in whatever buffer that window shows
		if vim.api.nvim_win_get_buf(0) ~= args.buf then
			return
		end

		local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
		local line_count = vim.api.nvim_buf_line_count(args.buf)

		if mark[1] > 0 and mark[1] <= line_count then
			local win = vim.api.nvim_get_current_win()
			vim.api.nvim_win_set_cursor(win, mark)
			vim.schedule(function()
				if vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == args.buf then
					vim.api.nvim_win_call(win, function()
						vim.cmd("normal! zz")
					end)
				end
			end)
		end
	end,
})

-- auto resize splits
vim.api.nvim_create_autocmd("VimResized", {
	command = "wincmd =",
})

-- show cursorline only in active window enable
vim.api.nvim_create_autocmd({ "WinEnter", "BufEnter" }, {
	group = vim.api.nvim_create_augroup("ActiveCursorline", {}),
	callback = function()
		vim.opt_local.cursorline = true
	end,
})

-- show cursorline only in active window enable
vim.api.nvim_create_autocmd({ "WinLeave", "BufLeave" }, {
	group = "ActiveCursorline",
	callback = function()
		vim.opt_local.cursorline = false
	end,
})
