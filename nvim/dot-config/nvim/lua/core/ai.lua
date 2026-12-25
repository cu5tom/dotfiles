-- Availability tracking for the local AI completion server (Strata).
--
-- AI completions are only wired into blink.cmp while the server is
-- reachable: a probe runs at startup and re-runs on a timer, so completions
-- stay silent when the server is down (instead of surfacing request errors)
-- and recover automatically once it comes back.

local M = {}

M.base_url = vim.env.STRATA_BASE_URL
M.api_key_env = "STRATA_API_KEY"

local function resolve_model()
	local ok, lines = pcall(vim.fn.readfile, vim.fn.expand("~/.config/opencode/opencode.json"))
	if not ok or not lines or #lines == 0 then
		return nil
	end
	local name = table.concat(lines, "\n"):match([["model"%s*:%s*"([^"]+)"]])
	if not name then
		return nil
	end
	return name:match("^[^/]*/(.*)$") or name
end

--- Model used for completion requests. Follows opencode.json, so
--- switching opencode's model makes nvim follow without a restart (see
--- refresh_model below); the probe re-resolves it from the server, which
--- is authoritative. nil until either source resolves one -- completions
--- only fire while the server is up, by which time it is set.
M.model = resolve_model()

local model_callbacks = {}

--- Register a callback fired with the new model id whenever it changes.
--- Completion plugins subscribe here instead of ai.lua naming one, so
--- swapping plugins only touches the plugin's own setup.
--- @param cb fun(model: string)
function M.on_model_change(cb)
	model_callbacks[#model_callbacks + 1] = cb
end

local unavailable_recheck_ms = 30 * 1000
local available_recheck_ms = 2 * 60 * 1000

local available = false
local probing = false
local timer
local check

local function schedule_next()
	if not timer then
		timer = vim.uv.new_timer()
	end
	-- one-shot; every probe reschedules the next one
	timer:start(available and available_recheck_ms or unavailable_recheck_ms, 0, vim.schedule_wrap(check))
end

--- Set M.model and notify registered listeners, so a model change takes
--- effect immediately instead of at the next restart.
local function set_model(new_model)
	if not new_model or new_model == M.model then
		return
	end
	M.model = new_model
	for _, cb in ipairs(model_callbacks) do
		pcall(cb, new_model) -- one plugin's error shouldn't block the rest
	end
end

--- Re-read opencode.json's model (fast, no network) -- used on buffer
--- entry so an edit there applies instantly. The probe below is the
--- authoritative source: it reads the model actually loaded on the server.
--- If nothing resolves, schedule the next probe and let the server decide
--- -- that case is the server being down anyway.
local function refresh_model()
	local new_model = resolve_model()
	if not new_model then
		schedule_next()
		return
	end
	set_model(new_model)
end

check = function()
	refresh_model()
	if timer then
		timer:stop() -- a manual re-probe shouldn't leave a stale one armed
	end
	if probing then
		return
	end

	local key = vim.env[M.api_key_env]
	if not M.base_url or not key or key == "" then
		available = false
		schedule_next()
		return
	end

	probing = true
	-- any non-200 answer (auth error, model missing, server down) means
	-- completions would fail, so only a clean 200 counts as available.
	-- The body lists the model(s) actually loaded -- that, not
	-- opencode.json, is the source of truth for M.model.
	local ok = pcall(vim.system, {
		"curl",
		"-sS", -- silent, but show errors (e.g. connection refused)
		"-m",
		"3",
		"-w",
		"\n%{http_code}",
		"-H",
		"Authorization: Bearer " .. key,
		M.base_url .. "/v1/models",
	}, { text = true }, function(res)
		vim.schedule(function()
			probing = false
			local body, code = res.stdout:match("^(.*)\n(%d+)$") -- greedy: last newline
			available = res.code == 0 and body ~= nil and tonumber(code) == 200
			if available then
				local id = body:match([["id"%s*:%s*"([^"]+)"]])
				if id then
					set_model(id)
				end
			end
			schedule_next()
		end)
	end)

	if not ok then
		-- curl missing or spawn failed; completions couldn't work anyway
		probing = false
		available = false
		schedule_next()
	end
end

function M.is_available()
	return available
end

-- force a re-probe (e.g. after starting the server manually)
M.check = check

-- re-check the model whenever a buffer is entered, so a switch in
-- opencode.json applies on the next file switch, not just on the timer
local model_group = vim.api.nvim_create_augroup("strata_model", { clear = true })
vim.api.nvim_create_autocmd("BufEnter", {
	group = model_group,
	callback = refresh_model,
})

-- first probe runs immediately
check()

return M
