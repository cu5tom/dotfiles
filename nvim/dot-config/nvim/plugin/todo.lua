-- :GenerateTODO[!] — collect TODO comments from the project into TODO.md.
--
-- - searches from the git repo root (falls back to cwd outside a repo)
-- - neutralizes RIPGREP_CONFIG_PATH (~/.ripgreprc forces --no-ignore) so
--   .gitignore rules and hidden-file defaults are respected
-- - entries carry `file:line` references
-- - the generator's own source is excluded (it contains the literal pattern)
-- - never clobbers an existing TODO.md without a bang (:GenerateTODO!)

local function project_root()
	local res = vim.system({ "git", "rev-parse", "--show-toplevel" }, { text = true }):wait()
	if res.code == 0 and res.stdout then
		local root = vim.trim(res.stdout)
		if root ~= "" and vim.fn.isdirectory(root) == 1 then
			return root
		end
	end
	return vim.fn.getcwd()
end

-- The generator's own source contains the literal search pattern, so exclude it
-- from the scan when it lives inside the repo (~/.config/nvim is a stow symlink,
-- so resolve through it before comparing paths).
local function self_glob(root)
	local script = debug.getinfo(1, "S").source:match("^@(.*)$")
	if not script then
		return nil
	end
	local real_script = vim.uv.fs_realpath(script) or script
	local real_root = vim.uv.fs_realpath(root) or root
	if real_script:sub(1, #real_root + 1) == real_root .. "/" then
		return "--glob=!" .. real_script:sub(#real_root + 2)
	end
	return nil
end

local function generate_todo(force)
	local root = project_root()
	local todo_path = root .. "/TODO.md"

	if not force and vim.fn.filereadable(todo_path) == 1 then
		if #vim.api.nvim_list_uis() == 0 then
			vim.notify("TODO.md already exists; use :GenerateTODO! to overwrite", vim.log.levels.WARN)
			return
		end
		if vim.fn.confirm("TODO.md already exists. Overwrite?", "&Yes\n&No", 2) ~= 1 then
			return
		end
	end

	-- RIPGREP_CONFIG_PATH=/dev/null opts out of the global ~/.ripgreprc, which
	-- would otherwise force --no-ignore and scan vendored/ignored directories.
	local args = { "rg", "--line-number", "--no-heading", "--color=never", "--glob=!TODO.md" }
	local exclude = self_glob(root)
	if exclude then
		table.insert(args, exclude)
	end
	table.insert(args, "TODO:")
	local res = vim.system(
		args,
		{ cwd = root, env = { RIPGREP_CONFIG_PATH = "/dev/null" }, text = true }
	):wait()

	if res.code == 1 then -- rg: no matches found
		vim.notify("No TODOs found in " .. root, vim.log.levels.INFO)
		return
	elseif res.code ~= 0 then
		vim.notify(
			"rg failed (exit " .. tostring(res.code) .. "): " .. ((res.stderr ~= "" and res.stderr) or "is rg installed?"),
			vim.log.levels.ERROR
		)
		return
	end

	local lines = { "# TODOs:" }
	local count = 0
	for line in (res.stdout or ""):gmatch("[^\r\n]+") do
		-- rg --no-heading --line-number output: path:lineno:text
		local file, lineno, text = line:match("^(.-):(%d+):(.*)$")
		if file then
			count = count + 1
			table.insert(lines, ("- [ ] %s (`%s:%s`)"):format(text:match("TODO:%s*(.*)$") or text, file, lineno))
		end
	end

	vim.fn.writefile(lines, todo_path)
	vim.notify(("Wrote %d TODO(s) to %s"):format(count, todo_path), vim.log.levels.INFO)
end

vim.api.nvim_create_user_command("GenerateTODO", function(opts)
	generate_todo(opts.bang)
end, {
	nargs = 0,
	bang = true,
	desc = "Collect project TODO comments into TODO.md (bang overwrites)",
})