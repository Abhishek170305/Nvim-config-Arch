--- Coordinates productivity modules and applies per-module options exactly once.
local M = { loaded = {}, errors = {}, initialized = false }

local DEFAULT_MODULES = {
    "finder", "terminal", "editing", "quickfix", "formatting",
    "folding", "git", "lsp_extra", "session",
}

M.modules = DEFAULT_MODULES

--- Load and initialize selected modules. Each module receives its own options table.
---@param opts table|nil { modules?: string[], [module_name]?: table|false }
function M.setup(opts)
    if M.initialized then
        return M
    end
    opts = opts or {}
    local modules = opts.modules or DEFAULT_MODULES

    for _, name in ipairs(modules) do
        if opts[name] ~= false then
            local ok_require, mod = pcall(require, "productivity." .. name)
            if not ok_require then
                M.errors[name] = tostring(mod)
                vim.notify("productivity: failed to load '" .. name .. "': " .. tostring(mod), vim.log.levels.ERROR)
            elseif type(mod.setup) ~= "function" then
                M.errors[name] = "module does not expose setup(opts)"
                vim.notify("productivity: module '" .. name .. "' has no setup()", vim.log.levels.ERROR)
            else
                local mod_opts = type(opts[name]) == "table" and opts[name] or {}
                local ok_setup, err = pcall(mod.setup, mod_opts)
                if ok_setup then
                    M.loaded[name] = mod
                    M.errors[name] = nil
                else
                    M.errors[name] = tostring(err)
                    vim.notify("productivity: setup failed for '" .. name .. "': " .. tostring(err), vim.log.levels.ERROR)
                end
            end
        end
    end

    vim.api.nvim_create_user_command("ProductivityHealth", M.health, {
        desc = "Show productivity module and external tool status",
        force = true,
    })
    M.initialized = true
    return M
end

function M.health()
    local lines = { "Productivity modules:" }
    for _, name in ipairs(DEFAULT_MODULES) do
        local status = M.loaded[name] and "loaded" or (M.errors[name] and ("ERROR: " .. M.errors[name]) or "disabled / not loaded")
        table.insert(lines, string.format("  %-12s %s", name, status))
    end

    table.insert(lines, "")
    table.insert(lines, "External tools:")
    local tools = {
        "git", "rg", "fd", "clangd", "clang-format", "jdtls",
        "basedpyright-langserver", "pyright-langserver", "ruff",
        "google-java-format", "prettier", "stylua", "sqls",
        "sqlfluff", "gopls", "rust-analyzer", "lua-language-server",
    }
    for _, bin in ipairs(tools) do
        local ok = vim.fn.executable(bin) == 1
        table.insert(lines, string.format("  %-26s %s", bin, ok and "installed" or "missing"))
    end
    vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO)
end

return M
