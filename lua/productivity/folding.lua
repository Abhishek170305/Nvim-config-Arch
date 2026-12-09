--- Native code folding with Treesitter support and large-file protection.
--- Initialize through `require("productivity").setup()`; direct use: `require("productivity.folding").setup()`.

local M = {}

M.config = {
    max_filesize = 100 * 1024, -- 100 KB: fall back to indent folding
    max_lines = 5000,
    huge_filesize = 1024 * 1024, -- 1 MB: fall back to manual folding
    huge_lines = 20000,
    foldlevel = 99,
    keymaps = true,
}

local state = {
    initialized = false,
}

--- Determine the optimal foldmethod for a buffer without stalling on large files.
---@param bufnr integer
---@return "expr"|"indent"|"manual"
function M.choose_foldmethod(bufnr)
    if not vim.api.nvim_buf_is_valid(bufnr) or vim.bo[bufnr].buftype ~= "" then
        return "manual"
    end

    local line_count = vim.api.nvim_buf_line_count(bufnr)
    local name = vim.api.nvim_buf_get_name(bufnr)
    local filesize = 0
    if name ~= "" then
        local stat = vim.uv.fs_stat(name)
        if stat then
            filesize = stat.size or 0
        end
    end

    if filesize > M.config.huge_filesize or line_count > M.config.huge_lines then
        return "manual"
    end
    if filesize > M.config.max_filesize or line_count > M.config.max_lines then
        return "indent"
    end

    local ok, parser = pcall(vim.treesitter.get_parser, bufnr)
    if ok and parser ~= nil then
        return "expr"
    end
    return "indent"
end

--- Apply folding options to a window displaying `bufnr`.
---@param bufnr integer
---@param winid integer|nil
function M.apply_window_folding(bufnr, winid)
    winid = winid or vim.api.nvim_get_current_win()
    if not vim.api.nvim_win_is_valid(winid) or not vim.api.nvim_buf_is_valid(bufnr) then
        return
    end
    if vim.bo[bufnr].buftype ~= "" then
        vim.wo[winid].foldmethod = "manual"
        vim.wo[winid].foldenable = false
        return
    end

    local method = M.choose_foldmethod(bufnr)
    vim.wo[winid].foldenable = true
    if method == "expr" then
        vim.wo[winid].foldmethod = "expr"
        vim.wo[winid].foldexpr = "v:lua.vim.treesitter.foldexpr()"
    elseif method == "indent" then
        vim.wo[winid].foldmethod = "indent"
    else
        vim.wo[winid].foldmethod = "manual"
    end
end

local function create_autocmds()
    local group = vim.api.nvim_create_augroup("ProductivityFolding", { clear = true })
    vim.api.nvim_create_autocmd({ "FileType", "BufWinEnter" }, {
        group = group,
        callback = function(ev)
            M.apply_window_folding(ev.buf, vim.api.nvim_get_current_win())
        end,
        desc = "Configure Treesitter/indent folding with large-file guard",
    })
end

local function create_commands()
    vim.api.nvim_create_user_command("FoldOpenAll", function()
        vim.cmd("normal! zR")
    end, { desc = "Open all folds in current buffer" })

    vim.api.nvim_create_user_command("FoldCloseAll", function()
        vim.cmd("normal! zM")
    end, { desc = "Close all folds in current buffer" })

    vim.api.nvim_create_user_command("FoldToggle", function()
        vim.cmd("normal! za")
    end, { desc = "Toggle fold under cursor" })
end

local function create_keymaps()
    vim.keymap.set("n", "<leader>zo", "zR", { desc = "Open all folds" })
    vim.keymap.set("n", "<leader>zc", "zM", { desc = "Close all folds" })
    vim.keymap.set("n", "<leader>za", "za", { desc = "Toggle fold under cursor" })
    vim.keymap.set("n", "<leader>zf", "zMzv", { desc = "Focus fold under cursor (close others)" })
end

--- Setup folding module.
---@param opts table|nil
function M.setup(opts)
    M.config = vim.tbl_deep_extend("force", M.config, opts or {})
    if state.initialized then
        return M
    end

    vim.opt.foldenable = true
    vim.opt.foldlevel = M.config.foldlevel
    vim.opt.foldlevelstart = M.config.foldlevel
    vim.opt.foldcolumn = "0"
    vim.opt.foldtext = "" -- Neovim 0.12: preserves syntax highlighting on folded lines

    create_autocmds()
    create_commands()
    if M.config.keymaps then
        create_keymaps()
    end

    -- Apply immediately to current buffer if already open.
    M.apply_window_folding(vim.api.nvim_get_current_buf(), vim.api.nvim_get_current_win())
    state.initialized = true
end

return M
