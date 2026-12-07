local M = {}
local MP = ...
local cfg = string.gmatch(package.config, "(%S+)")
local dirsep, pathsep, pathmark = cfg() or "/", cfg() or ";", cfg() or "?"

function M.openLibs()
	string.dircat = function(...)
		return table.concat({ ... }, dirsep)
	end
	string.pathcat = function(...)
		return table.concat({ ... }, pathsep)
	end
	string.relpath = function(str, sub, n)
		local result = {}
		n = type(sub) == "string" and n or sub
		if type(n) == "number" and n > 0 then
			for match in (str .. "."):gmatch("(.-)%.") do
				table.insert(result, match)
			end
			while n > 0 do
				table.remove(result)
				n = n - 1
			end
		else
			table.insert(result, str)
		end
		if type(sub) == "string" then
			table.insert(result, sub)
		end
		return #result == 1 and result[1] or table.concat(result, ".")
	end
	if not table.pack then
		table.pack = function(...)
			return { n = select("#", ...), ... }
		end
	end
	function string.escapepat(str)
		return string.gsub(str, "[^%w]", "%%%1")
	end
	---@param orig any
	---@param seen? table
	---@return any
	local function deepcopy(orig, seen)
		seen = seen or {}
		-- memoize to prevent cycles
		if seen[orig] then
			return seen[orig]
		end
		local orig_type = type(orig)
		local copy
		if orig_type == "table" then
			copy = {}
			seen[orig] = copy
			for k, v in next, orig, nil do
				copy[deepcopy(k, seen)] = deepcopy(v, seen)
			end
			local mt = debug.getmetatable(orig)
			if mt then
				pcall(debug.setmetatable, copy, deepcopy(mt, seen))
			end
		else
			copy = orig
		end
		return copy
	end
	table.deepcopy = deepcopy
	_G.sh = require("shelly").sh()
	_G.inspect = require(MP:relpath("inspect"))
	os.env = require("osenv")
	_G.uv = require("luv")
	package.add_dir = function(dir, ty)
		dir = dir:sub(-1) == dirsep and dir:sub(1, -2) or dir
		if not ty or ty == "lua" then
			package.path = dir:dircat(pathmark .. ".lua"):pathcat(dir:dircat(pathmark, "init.lua"), package.path)
		elseif ty == "c" then
			package.cpath = dir:dircat(pathmark .. ".so"):pathcat(package.cpath)
		elseif ty == "fnl" then
			package.fnlPath = dir:dircat(pathmark .. ".fnl")
				:pathcat(dir:dircat(pathmark, "init.fnl"), package.fnlPath)
		elseif ty == "fnlm" then
			package.fnlMacroPath = dir:dircat(pathmark .. ".fnlm")
				:pathcat(dir:dircat(pathmark, "init.fnlm"), package.fnlMacroPath)
		end
	end
	do
		-- NOTE: requiring this also adds the fnl dir in this package to the package.fnlPath and package.fnlMacroPath
		-- It also requires package.add_dir already be defined
		local ok
		ok, _G.nixInfo = pcall(require, "nixInfo")
		if not ok then
			package.loaded.nixInfo = setmetatable({}, {
				__call = function(_, default)
					return default
				end,
			})
			_G.nixInfo = require("nixInfo")
		end
	end

	local fnf = require("fn_finder")
	local searchModule = fnf.searchModule
	fnf.fnl.install({
		search_opts = {
			path = function(name, mp)
				local fp = package.fnlPath or ""
				if fp ~= "" then
					fp = fp .. pathsep .. mp
				else
					fp = mp
				end
				return searchModule(name, fp)
			end,
			macroPath = function(name, mp)
				local fp = package.fnlMacroPath or ""
				if fp ~= "" then
					fp = fp .. pathsep .. mp
				else
					fp = mp
				end
				return searchModule(name, fp)
			end,
		},
		cache_opts = { cache_dir = "/tmp/fn_finder_cache_fnl" },
		-- hack: a unique value (will be hashed into bytecode cache for extra invalidation safety)
		nixHash = nixInfo(nil, "nixOutPath"),
	})
end

function M.initRepl()
	M.openLibs()
	local repl = require(MP:relpath("repl"))
	repl.inspect = table.deepcopy(inspect)
	-- repl.inspect.Options.getmetatable = debug.getmetatable
	repl()
end

return M
