--- Safe formatting system:
--- - Direct CLI formatters via `vim.system`: clang-format, google-java-format, ruff, prettier, stylua, sqlfluff/sqlfmt/pg_format
--- - Single-client LSP fallback (prevents duplicate formatting from multiple attached LSP clients)
--- - Never overwrites buffer if formatter fails or errors
--- - Upgrades <leader>f (n/x) while preserving its existing formatting intent
--- Initialize through `require("productivity").setup()`; direct use: `require("productivity.formatting").setup()`.

local M = {}

M.config = {
    format_on_save = false,
    timeout_ms = 2500,
    keymaps = true,
    -- Priority list per filetype; first executable found wins.
    formatters_by_ft = {
        c = { "clang_format" },
        cpp = { "clang_format" },
        objc = { "clang_format" },
        objcpp = { "clang_format" },
        cuda = { "clang_format" },
        java = { "google_java_format" },
        python = { "ruff" },
        javascript = { "prettier" },
        javascriptreact = { "prettier" },
        typescript = { "prettier" },
        typescriptreact = { "prettier" },
        json = { "prettier" },
        jsonc = { "prettier" },
        html = { "prettier" },
        css = { "prettier" },
        scss = { "prettier" },
        yaml = { "prettier" },
        markdown = { "prettier" },
        lua = { "stylua" },
        sql = { "sqlfluff", "sqlfmt", "pg_format" },
        mysql = { "sqlfluff", "sqlfmt", "pg_format" },
        plsql = { "sqlfluff", "pg_format" },
    },
    -- External formatters are preferred when installed. LSP remains a fallback.
    lsp_ignore = {},
}

local state = {
    initialized = false,
}

local FORMATTERS = {
    clang_format = {
        supports_range = true,
        cmd = "clang-format",
        args = function(ctx)
            local args = { "--assume-filename=" .. ctx.filename }
            if ctx.range then
                table.insert(args, string.format("--lines=%d:%d", ctx.range.start_line, ctx.range.end_line))
            end
            return args
        end,
    },
    google_java_format = {
        supports_range = true,
        cmd = "google-java-format",
        args = function(ctx)
            local args = {}
            if ctx.range then
                table.insert(args, string.format("--lines=%d:%d", ctx.range.start_line, ctx.range.end_line))
            end
            table.insert(args, "-")
            return args
        end,
    },
    ruff = {
        supports_range = false,
        cmd = "ruff",
        args = function(ctx)
            local args = { "format", "--stdin-filename", ctx.filename }
            if ctx.range then
                table.insert(args, string.format("--range=%d-%d", ctx.range.start_line, ctx.range.end_line))
            end
            table.insert(args, "-")
            return args
        end,
    },
    prettier = {
        cmd = "prettier",
        args = function(ctx)
            return { "--stdin-filepath", ctx.filename }
        end,
    },
    stylua = {
        cmd = "stylua",
        args = function(ctx)
            return { "--stdin-filepath", ctx.filename, "-" }
        end,
    },
    sqlfluff = {
        cmd = "sqlfluff",
        args = function(ctx)
            local has_cfg = vim.fs.root(ctx.cwd, { ".sqlfluff", "pyproject.toml", "setup.cfg" }) ~= nil
            if has_cfg then
                return { "format", "-" }
            end
            return { "format", "--dialect", "ansi", "-" }
        end,
    },
    sqlfmt = {
        cmd = "sqlfmt",
        args = function()
            return { "-" }
        end,
    },
    pg_format = {
        cmd = "pg_format",
        args = function()
            return { "-" }
        end,
    },
}

--- Pick the first installed external formatter configured for `ft`.
---@param ft string
---@return string|nil name, table|nil spec
local function resolve_formatter(ft)
    local list = M.config.formatters_by_ft[ft]
    if not list then
        return nil, nil
    end
    for _, name in ipairs(list) do
        local spec = FORMATTERS[name]
        if spec and vim.fn.executable(spec.cmd) == 1 then
            return name, spec
        end
    end
    return nil, nil
end

--- Pick a single formatting-capable LSP client to prevent duplicate formatting.
---@param bufnr integer
---@return vim.lsp.Client|nil
local function resolve_lsp_client(bufnr, range)
    local method = range and "textDocument/rangeFormatting" or "textDocument/formatting"
    local clients = vim.lsp.get_clients({ bufnr = bufnr, method = method })
    if #clients == 0 then
        return nil
    end
    for _, client in ipairs(clients) do
        if not M.config.lsp_ignore[client.name] then
            return client
        end
    end
    return nil
end

--- Run an external formatter safely via stdin; never modifies buffer on failure.
---@param bufnr integer
---@param name string
---@param spec table
---@param range table|nil { start_line: integer, end_line: integer }
---@return boolean ok
local function run_external_formatter(bufnr, name, spec, range)
    local bufname = vim.api.nvim_buf_get_name(bufnr)
    local filename = bufname ~= "" and bufname or ("stdin." .. (vim.bo[bufnr].filetype ~= "" and vim.bo[bufnr].filetype or "txt"))
    local cwd = bufname ~= "" and vim.fs.dirname(bufname) or vim.fn.getcwd()

    local orig_lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
    local orig_text = table.concat(orig_lines, "\n")
    if vim.bo[bufnr].eol and orig_text ~= "" then
        orig_text = orig_text .. "\n"
    end

    local cmd = { spec.cmd }
    vim.list_extend(cmd, spec.args({ filename = filename, cwd = cwd, range = range }))

    local ok_sys, res = pcall(function()
        return vim.system(cmd, { stdin = orig_text, text = true, cwd = cwd }):wait(M.config.timeout_ms)
    end)

    if not ok_sys or not res then
        vim.notify("Formatter '" .. name .. "' failed to execute", vim.log.levels.ERROR)
        return false
    end

    if res.code ~= 0 then
        local err_msg = vim.trim(res.stderr or "")
        if err_msg == "" then
            err_msg = "exit code " .. tostring(res.code)
        end
        vim.notify(string.format("Formatter '%s' failed (buffer unchanged): %s", name, err_msg), vim.log.levels.ERROR)
        return false
    end

    local stdout = res.stdout or ""
    if stdout == "" and orig_text ~= "" then
        vim.notify(
            string.format("Formatter '%s' returned empty output; buffer left unchanged", name),
            vim.log.levels.ERROR
        )
        return false
    end

    local new_lines = vim.split(stdout, "\n", { plain = true })
    if #new_lines > 0 and new_lines[#new_lines] == "" and stdout:sub(-1) == "\n" then
        table.remove(new_lines, #new_lines)
    end

    if vim.deep_equal(orig_lines, new_lines) then
        return true
    end

    local view = vim.fn.winsaveview()
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, new_lines)
    vim.fn.winrestview(view)
    return true
end

--- Format current (or specified) buffer using external formatter first, then single-client LSP fallback.
---@param opts table|nil { bufnr?: integer, range?: table, silent_no_formatter?: boolean }
---@return boolean ok
function M.format(opts)
    opts = opts or {}
    local bufnr = opts.bufnr or vim.api.nvim_get_current_buf()
    if not vim.api.nvim_buf_is_valid(bufnr) or not vim.bo[bufnr].modifiable or vim.bo[bufnr].buftype ~= "" then
        return false
    end

    local range = opts.range
    if not range then
        local mode = vim.fn.mode()
        if mode == "v" or mode == "V" or mode == "\22" then
            local s = vim.fn.line("v")
            local e = vim.fn.line(".")
            if s > e then
                s, e = e, s
            end
            range = { start_line = s, end_line = e }
        end
    end

    local ft = vim.bo[bufnr].filetype
    local fmt_name, fmt_spec = resolve_formatter(ft)
    if fmt_name and fmt_spec and (not range or fmt_spec.supports_range) then
        return run_external_formatter(bufnr, fmt_name, fmt_spec, range)
    end

    local lsp_client = resolve_lsp_client(bufnr, range ~= nil)
    if lsp_client then
        local lsp_range = nil
        if range then
            lsp_range = {
                -- vim.lsp.buf.format() expects Neovim's (1, 0)-indexed positions.
                start = { range.start_line, 0 },
                ["end"] = { range.end_line, 2147483647 },
            }
        end
        local ok_lsp, err_lsp = pcall(vim.lsp.buf.format, {
            bufnr = bufnr,
            timeout_ms = M.config.timeout_ms,
            range = lsp_range,
            filter = function(c)
                return c.id == lsp_client.id
            end,
        })
        if not ok_lsp then
            vim.notify("LSP formatting failed: " .. tostring(err_lsp), vim.log.levels.ERROR)
            return false
        end
        return true
    end

    if range and fmt_name and fmt_spec and not fmt_spec.supports_range then
        vim.notify(
            string.format("%s cannot safely format a selection; no range-capable LSP formatter is attached", fmt_name),
            vim.log.levels.WARN
        )
        return false
    end

    if not opts.silent_no_formatter then
        local configured = M.config.formatters_by_ft[ft]
        if configured then
            vim.notify(
                string.format("No installed formatter for '%s' (expected: %s)", ft, table.concat(configured, ", ")),
                vim.log.levels.WARN
            )
        else
            vim.notify("No formatter or formatting LSP available for filetype: " .. (ft ~= "" and ft or "<none>"), vim.log.levels.INFO)
        end
    end
    return false
end

--- Toggle format-on-save (buffer-local if `!`, otherwise global).
---@param buf_only boolean|nil
function M.toggle_format_on_save(buf_only)
    if buf_only then
        local current = vim.b.productivity_format_on_save
        if current == nil then
            current = M.config.format_on_save
        end
        vim.b.productivity_format_on_save = not current
        vim.notify(
            "Buffer format-on-save: " .. (vim.b.productivity_format_on_save and "ON" or "OFF"),
            vim.log.levels.INFO
        )
        return
    end
    M.config.format_on_save = not M.config.format_on_save
    vim.notify("Global format-on-save: " .. (M.config.format_on_save and "ON" or "OFF"), vim.log.levels.INFO)
end

--- Show active formatter / LSP status for the current buffer.
function M.info()
    local bufnr = vim.api.nvim_get_current_buf()
    local ft = vim.bo[bufnr].filetype
    local name, spec = resolve_formatter(ft)
    local lsp_client = resolve_lsp_client(bufnr)

    local lines = {
        string.format("Filetype: %s", ft ~= "" and ft or "<none>"),
        string.format("External formatter: %s", name and (name .. " (" .. spec.cmd .. ")") or "none available"),
        string.format("LSP fallback: %s", lsp_client and lsp_client.name or "none"),
        string.format(
            "Format on save: global=%s, buffer=%s",
            tostring(M.config.format_on_save),
            tostring(vim.b[bufnr].productivity_format_on_save)
        ),
    }
    vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO)
end

local function create_autocmds()
    local group = vim.api.nvim_create_augroup("ProductivityFormatting", { clear = true })
    vim.api.nvim_create_autocmd("BufWritePre", {
        group = group,
        callback = function(ev)
            local buf_override = vim.b[ev.buf].productivity_format_on_save
            local enabled = M.config.format_on_save
            if buf_override ~= nil then
                enabled = buf_override
            end
            if not enabled or vim.g.disable_autoformat or vim.b[ev.buf].disable_autoformat then
                return
            end
            M.format({ bufnr = ev.buf, silent_no_formatter = true })
        end,
        desc = "Optional safe format-on-save",
    })
end

local function create_commands()
    vim.api.nvim_create_user_command("Format", function(opts)
        local range = nil
        if opts.range == 2 then
            range = { start_line = opts.line1, end_line = opts.line2 }
        end
        M.format({ range = range })
    end, { range = true, desc = "Format buffer or range safely" })

    vim.api.nvim_create_user_command("FormatToggle", function(opts)
        M.toggle_format_on_save(opts.bang)
    end, { bang = true, desc = "Toggle format-on-save (! for buffer-only)" })

    vim.api.nvim_create_user_command("FormatInfo", M.info, { desc = "Show formatter info for current buffer" })
end

local function create_keymaps()
    -- Upgrades <leader>f (already intended for formatting in lua/lsp.lua) to safe formatting in n & x modes.
    vim.keymap.set({ "n", "x" }, "<leader>f", function()
        M.format()
    end, { desc = "Format buffer or selection safely" })
    vim.keymap.set("n", "<leader>tf", function()
        M.toggle_format_on_save(false)
    end, { desc = "Toggle global format-on-save" })
end

--- Setup formatting module.
---@param opts table|nil
function M.setup(opts)
    M.config = vim.tbl_deep_extend("force", M.config, opts or {})
    if state.initialized then
        return M
    end
    create_autocmds()
    create_commands()
    if M.config.keymaps then
        create_keymaps()
    end
    state.initialized = true
end

return M
