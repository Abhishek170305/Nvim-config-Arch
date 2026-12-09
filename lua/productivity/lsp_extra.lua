--- LSP & diagnostics enhancements without modifying lua/lsp.lua.
--- Provides:
--- - Diagnostic display polish & severity-based navigation (preserving df, [d, ]d, [D, ]D)
--- - MiniExtra LSP pickers (document symbols, workspace symbols, references, definitions, implementations)
--- - Explicit `enable_servers()` helper for clangd, jdtls, basedpyright/pyright, sqls/sqlls
--- - LSP formatting fallback and optional language-server activation
--- Initialize through `require("productivity").setup()`; direct use: `require("productivity.lsp_extra").setup()`.

local M = {}

M.config = {
    keymaps = true,
    -- Enable optional servers only when their executables are actually available.
    auto_enable_servers = true,
    servers = {
        clangd = {
            bin = "clangd",
            config = {
                cmd = {
                    "clangd",
                    "--background-index",
                    "--clang-tidy",
                    "--completion-style=detailed",
                    "--header-insertion=iwyu",
                },
            },
        },
        jdtls = {
            bin = "jdtls",
            config = {},
        },
        basedpyright = {
            bin = "basedpyright-langserver",
            config = {},
        },
        pyright = {
            bin = "pyright-langserver",
            config = {},
        },
        sqls = {
            bin = "sqls",
            config = {},
        },
        sqlls = {
            bin = "sql-language-server",
            config = {},
        },
    },
}

local state = {
    initialized = false,
}

--- Helper to invoke MiniExtra.pickers.lsp with graceful fallback to native vim.lsp.buf.
---@param scope string
---@param fallback function|nil
local function lsp_pick(scope, fallback)
    local ok, extra = pcall(require, "mini.extra")
    if ok then
        if not _G.MiniExtra then
            extra.setup()
        end
        local ok_call, err = pcall(extra.pickers.lsp, { scope = scope })
        if ok_call then
            return
        end
        vim.notify("LSP picker (" .. scope .. "): " .. tostring(err), vim.log.levels.WARN)
    end
    if fallback then
        fallback()
    end
end

--- Configure cleaner diagnostic UI while preserving existing virtual_text = true.
local function configure_diagnostics()
    vim.diagnostic.config({
        virtual_text = {
            spacing = 2,
            source = "if_many",
        },
        severity_sort = true,
        float = {
            border = "rounded",
            source = "if_many",
        },
    })
end

--- Explicitly configure and enable optional language servers if their executables exist.
--- Safe to call from init.lua: `require("productivity.lsp_extra").enable_servers()`.
---@param names string[]|nil Optional subset of server names
---@return table enabled, table skipped
function M.enable_servers(names)
    local targets = names or { "clangd", "jdtls", "basedpyright", "pyright", "sqls", "sqlls" }
    local enabled, skipped = {}, {}

    -- Prefer basedpyright over pyright if both are installed.
    local has_basedpyright = vim.fn.executable(M.config.servers.basedpyright.bin) == 1
    local has_sqls = vim.fn.executable(M.config.servers.sqls.bin) == 1

    for _, name in ipairs(targets) do
        local spec = M.config.servers[name]
        if not spec then
            table.insert(skipped, { name = name, reason = "unknown server" })
        elseif name == "pyright" and has_basedpyright then
            table.insert(skipped, { name = name, reason = "basedpyright preferred" })
        elseif name == "sqlls" and has_sqls then
            table.insert(skipped, { name = name, reason = "sqls preferred" })
        elseif vim.fn.executable(spec.bin) ~= 1 then
            table.insert(skipped, { name = name, reason = spec.bin .. " not installed" })
        else
            if spec.config and next(spec.config) ~= nil then
                vim.lsp.config(name, spec.config)
            end
            vim.lsp.enable(name)
            table.insert(enabled, name)
        end
    end

    return enabled, skipped
end

--- Show attached LSP clients and optional server binary availability.
function M.status()
    local attached = {}
    for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
        table.insert(attached, client.name)
    end
    local lines = {
        "Attached to current buffer: " .. (#attached > 0 and table.concat(attached, ", ") or "none"),
        "Optional server binaries:",
    }
    for name, spec in pairs(M.config.servers) do
        local ok = vim.fn.executable(spec.bin) == 1
        table.insert(lines, string.format("  %-13s (%s): %s", name, spec.bin, ok and "installed" or "missing"))
    end
    vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO)
end

local function create_commands()
    vim.api.nvim_create_user_command("LspExtraEnable", function()
        local enabled, skipped = M.enable_servers()
        local msg = "Enabled: " .. (#enabled > 0 and table.concat(enabled, ", ") or "none")
        if #skipped > 0 then
            local s = {}
            for _, item in ipairs(skipped) do
                table.insert(s, item.name .. " (" .. item.reason .. ")")
            end
            msg = msg .. "\nSkipped: " .. table.concat(s, ", ")
        end
        vim.notify(msg, vim.log.levels.INFO)
    end, { desc = "Enable installed optional LSP servers (clangd, jdtls, basedpyright, sqls)" })

    vim.api.nvim_create_user_command("LspExtraStatus", M.status, { desc = "Show LSP client and binary status" })
end

local function create_keymaps()
    -- Preserves gd, df, <leader>f and Neovim 0.12 defaults (grn, gra, grr, gri, grt, gO, [d, ]d).
    vim.keymap.set("n", "<leader>ls", function()
        lsp_pick("document_symbol", vim.lsp.buf.document_symbol)
    end, { desc = "LSP document symbols" })
    vim.keymap.set("n", "<leader>lS", function()
        lsp_pick("workspace_symbol_live", function()
            vim.lsp.buf.workspace_symbol("")
        end)
    end, { desc = "LSP workspace symbols (live)" })
    vim.keymap.set("n", "<leader>lr", function()
        lsp_pick("references", vim.lsp.buf.references)
    end, { desc = "LSP references" })
    vim.keymap.set("n", "<leader>ld", function()
        lsp_pick("definition", vim.lsp.buf.definition)
    end, { desc = "LSP definitions" })
    vim.keymap.set("n", "<leader>li", function()
        lsp_pick("implementation", vim.lsp.buf.implementation)
    end, { desc = "LSP implementations" })
    vim.keymap.set({ "n", "x" }, "<leader>la", vim.lsp.buf.code_action, { desc = "LSP code action" })
    vim.keymap.set("n", "<leader>ln", vim.lsp.buf.rename, { desc = "LSP rename symbol" })
    vim.keymap.set("n", "<leader>lh", vim.lsp.buf.hover, { desc = "LSP hover documentation" })

    vim.keymap.set("n", "<leader>le", function()
        vim.diagnostic.jump({ count = 1, severity = vim.diagnostic.severity.ERROR })
    end, { desc = "Next error diagnostic" })
    vim.keymap.set("n", "<leader>lE", function()
        vim.diagnostic.jump({ count = -1, severity = vim.diagnostic.severity.ERROR })
    end, { desc = "Previous error diagnostic" })
    vim.keymap.set("n", "<leader>lw", function()
        vim.diagnostic.jump({ count = 1, severity = { min = vim.diagnostic.severity.WARN } })
    end, { desc = "Next warning/error diagnostic" })
    vim.keymap.set("n", "<leader>lW", function()
        vim.diagnostic.jump({ count = -1, severity = { min = vim.diagnostic.severity.WARN } })
    end, { desc = "Previous warning/error diagnostic" })
    vim.keymap.set("n", "<leader>lD", vim.diagnostic.open_float, { desc = "Show line diagnostics float" })
    vim.keymap.set("n", "<leader>lI", M.status, { desc = "Show LSP status" })
end

--- Setup lsp_extra module.
---@param opts table|nil
function M.setup(opts)
    M.config = vim.tbl_deep_extend("force", M.config, opts or {})
    if state.initialized then
        return M
    end
    configure_diagnostics()
    create_commands()
    if M.config.keymaps then
        create_keymaps()
    end
    if M.config.auto_enable_servers then
        M.enable_servers()
    end
    state.initialized = true
end

return M
