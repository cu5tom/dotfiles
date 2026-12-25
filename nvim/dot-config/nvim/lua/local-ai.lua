---@class LocalAiOptions
---@field apiKeyEnv string|nil Name of the environment variable holding the API key.
---@field apiOfflineCheckInterval integer Milliseconds to wait before re-probing while the API is unreachable.
---@field apiOnlineCheckIntervall integer Milliseconds to wait before re-probing while the API is reachable.
---@field apiBaseUrl string|nil API base URL, including the /v1 version prefix.

---@class LocalAiSetupOptions
---@field apiKeyEnv? string Name of the environment variable holding the API key.
---@field apiOfflineCheckInterval? integer Milliseconds to wait before re-probing while the API is unreachable.
---@field apiOnlineCheckIntervall? integer Milliseconds to wait before re-probing while the API is reachable.
---@field apiBaseUrl? string Literal API base URL, including the /v1 version prefix.

---@class LocalAi
local M = { }

---@type string|nil
local apiKey
---@type fun(model: string)[]
local callbacks = {}
local isAvailable = false
local isProbing = false
---@type uv.uv_timer_t|nil
local timer

---@type LocalAiOptions
local defaults = {
	apiKeyEnv = nil,
	apiOfflineCheckInterval = 60 * 1000,
	apiOnlineCheckIntervall = 2 * 60 * 1000,
	apiBaseUrl = nil,
}

---@type LocalAiOptions
local options

local function scheduleNext()
	if not timer then
		timer = assert(vim.uv.new_timer())
	end

	timer:start(
		isAvailable and options.apiOnlineCheckIntervall or options.apiOfflineCheckInterval,
		0,
		vim.schedule_wrap(M.check)
	)
end

local function normalizeBaseUrl(url)
	return (url:gsub("/$", ""))
end

local function setModel(model)
	if not model or model == M.model then
		return
	end

	M.model = model

	for _, callback in ipairs(callbacks) do
		pcall(callback, model)
	end
end

function M.check()
	if timer then
		timer:stop()
	end

	if isProbing then
		return
	end

	if not M.apiBaseUrl or not apiKey or apiKey == "" then
    isAvailable = false
    scheduleNext()
    return
	end

	isProbing = true

	local ok = pcall(vim.system, {
		"curl",
		"-sS", -- silent, but show errors (e.g. connection refused)
		"-m",
		"3",
		"-w",
		"\n%{http_code}",
		"-H",
		"Authorization: Bearer " .. apiKey,
		M.apiBaseUrl .. "/models",
	}, { text = true }, function(res)
		vim.schedule(function()
			isProbing = false
			local body, code = res.stdout:match("^(.*)\n(%d+)$") -- greedy: last newline
			isAvailable = res.code == 0 and body ~= nil and tonumber(code) == 200
			if isAvailable then
				local id = body:match([["id"%s*:%s*"([^"]+)"]])
				if id then
					setModel(id)
				end
			end
			scheduleNext()
		end)
	end)

	if not ok then
	  isProbing = false
	  isAvailable = false
	  M.model = nil
	  scheduleNext()
	end
end

---@return boolean Whether the API was reachable at the last probe.
function M.isAvailable()
  return isAvailable
end

---@param cb fun(model: string) Invoked with the new model id whenever it changes.
function M.onModelChange(cb)
	callbacks[#callbacks + 1] = cb
end

---@param opts? LocalAiSetupOptions Overrides merged over `defaults`; omitted fields keep their defaults.
function M.setup(opts)
	options = vim.tbl_deep_extend("force", defaults, opts or {})

  -- Strip a trailing "/" so appending "/..." doesn't double it up.
  if options.apiBaseUrl then
    options.apiBaseUrl = normalizeBaseUrl(options.apiBaseUrl)
  end

  if not options.apiKeyEnv then
    return
  end

  apiKey = vim.env[options.apiKeyEnv]

  if not options.apiBaseUrl or not apiKey or apiKey == "" then
    return
  end

  M.apiBaseUrl = options.apiBaseUrl
  M.apiKeyEnv = options.apiKeyEnv

  local localAiGroup = vim.api.nvim_create_augroup("LocalAiGroup", { clear = true })
  vim.api.nvim_create_autocmd("BufEnter", {
	  group = localAiGroup,
	  -- re-probe on buffer entry so a server started after nvim is picked up
	  callback = M.check,
  })

	M.check()
end

return M
