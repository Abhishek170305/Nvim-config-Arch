--- Code editing & refactoring helpers:
--- - mini.ai advanced textobjects (+ mini.extra gen_ai_spec)
--- - mini.pairs (only if not already active, compatible with mini.completion)
--- - mini.surround verification (already set up in pack.lua)
--- - Normal-mode line movement (only where missing; visual J/K already exist)
--- - Reindentation, whitespace trimming, register/clipboard helpers, and workflow cheatsheet
--- Initialize through `require("productivity").setup()`; direct use: `require("productivity.editing").setup()`.

local M = {}

M.config = {
    enable_ai = true,
    enable_pairs = true,
    keymaps = true,
}

local state = {
    initialized = false,
}

--- Configure mini.ai with extra textobjects if available.
local function setup_ai()
    if not M.config.enable_ai then
        return
    end
    local ok_ai, ai = pcall(require, "mini.ai")
    if not ok_ai then
        vim.notify("productivity.editing: mini.ai not available: " .. tostring(ai), vim.log.levels.WARN)
        return
    end

    local custom = {}
    local ok_extra, extra = pcall(require, "mini.extra")
    if ok_extra and extra.gen_ai_spec then
        custom.B = extra.gen_ai_spec.buffer()
        custom.D = extra.gen_ai_spec.diagnostic()
        custom.I = extra.gen_ai_spec.indent()
        custom.L = extra.gen_ai_spec.line()
        custom.N = extra.gen_ai_spec.number()
    end

    ai.setup({
        n_lines = 500,
        custom_textobjects = custom,
        mappings = {
            -- Preserve Neovim 0.12 built-in Visual-mode Treesitter incremental selection (`an` / `in`).
            around_next = "",
            inside_next = "",
        },
    })
end

--- Enable mini.pairs if not already active, keeping <CR> compatible with mini.completion.
local function setup_pairs()
    if not M.config.enable_pairs then
        return
    end
    if _G.MiniPairs ~= nil then
        return
    end
    local ok, pairs_mod = pcall(require, "mini.pairs")
    if not ok then
        vim.notify("productivity.editing: mini.pairs not available: " .. tostring(pairs_mod), vim.log.levels.WARN)
        return
    end
    pairs_mod.setup()

    -- Ensure <CR> accepts a selected completion item before expanding pairs.
    vim.keymap.set("i", "<CR>", function()
        if vim.fn.pumvisible() == 1 and vim.fn.complete_info({ "selected" }).selected ~= -1 then
            return "\25" -- <C-y>
        end
        return pairs_mod.cr()
    end, { expr = true, replace_keycodes = false, desc = "Confirm completion or expand pair newline" })
end

--- Reindent entire buffer while preserving cursor position and scroll view.
function M.reindent_buffer()
    local view = vim.fn.winsaveview()
    vim.cmd("silent normal! gg=G")
    vim.fn.winrestview(view)
    vim.notify("Reindented buffer", vim.log.levels.INFO)
end

--- Remove trailing whitespace in buffer without clobbering cursor or search register.
function M.trim_whitespace()
    if not vim.bo.modifiable or vim.bo.readonly then
        vim.notify("Buffer is not modifiable", vim.log.levels.WARN)
        return
    end
    local view = vim.fn.winsaveview()
    vim.cmd([[keeppatterns %s/\s\+$//e]])
    vim.fn.winrestview(view)
    vim.notify("Trimmed trailing whitespace", vim.log.levels.INFO)
end

--- Copy current buffer path to system clipboard (`+` register).
---@param mode "relative"|"absolute"|"filename"
function M.copy_path(mode)
    local name = vim.api.nvim_buf_get_name(0)
    if name == "" then
        vim.notify("Current buffer has no file path", vim.log.levels.WARN)
        return
    end
    local out = name
    if mode == "relative" then
        out = vim.fn.fnamemodify(name, ":.")
    elseif mode == "filename" then
        out = vim.fn.fnamemodify(name, ":t")
    end
    vim.fn.setreg("+", out)
    vim.notify("Copied path: " .. out, vim.log.levels.INFO)
end

--- Select the current code/indent block using mini.ai `vii` or fallback indent scan.
function M.select_code_block()
    if _G.MiniAi ~= nil then
        vim.cmd("normal vii")
        return
    end
    local cur = vim.fn.line(".")
    local base_indent = vim.fn.indent(cur)
    local top, bot = cur, cur
    local last = vim.fn.line("$")
    while top > 1 and (vim.fn.getline(top - 1):match("^%s*$") or vim.fn.indent(top - 1) >= base_indent) do
        top = top - 1
    end
    while bot < last and (vim.fn.getline(bot + 1):match("^%s*$") or vim.fn.indent(bot + 1) >= base_indent) do
        bot = bot + 1
    end
    vim.api.nvim_win_set_cursor(0, { top, 0 })
    vim.cmd("normal! V")
    vim.api.nvim_win_set_cursor(0, { bot, 0 })
end

--- Open registers picker if mini.extra is available, else show `:registers`.
function M.pick_registers()
    local ok, extra = pcall(require, "mini.extra")
    if ok then
        if not _G.MiniExtra then
            extra.setup()
        end
        return extra.pickers.registers()
    end
    vim.cmd("registers")
end

--- Open marks picker if mini.extra is available, else show `:marks`.
function M.pick_marks()
    local ok, extra = pcall(require, "mini.extra")
    if ok then
        if not _G.MiniExtra then
            extra.setup()
        end
        return extra.pickers.marks()
    end
    vim.cmd("marks")
end

--- Open a read-only scratch buffer with macro, mark, surround, and textobject workflows.
function M.show_guide()
    local lines = {
        "=== Editing Workflows: Macros, Marks, Surround & Textobjects ===",
        "",
        "MACROS:",
        "  qq          Start recording macro into register 'q'",
        "  q           Stop recording",
        "  @q          Play macro 'q' once (5@q runs 5 times)",
        "  @@          Repeat last played macro",
        "  qQ          Append further commands to register 'q' (uppercase)",
        "  :'<,'>normal @q   Run macro 'q' on every visually selected line",
        '  "qp / "qy   Paste or yank macro text to edit it in a buffer',
        "",
        "MARKS:",
        "  m{a-z}      Set buffer-local mark (e.g. ma)",
        "  m{A-Z}      Set global file mark across files (e.g. mA)",
        "  '{a-z}      Jump to line of mark; `{a-z} jumps to exact line & column",
        "  '' / ``     Jump back to previous jump position",
        "  '. / `.     Jump to last edit position",
        "  :delmarks!  Delete all lowercase marks in current buffer",
        "  <leader>em  Fuzzy-pick marks (mini.extra)",
        "",
        "REGISTERS & CLIPBOARD:",
        '  "+y / "+p   System clipboard yank / paste (already synced via unnamedplus)',
        '  "_d         Black-hole delete (also mapped to <leader>d and visual p)',
        '  "0p         Paste most recent yank (ignores intermediate deletes)',
        "  <leader>ey  Copy relative file path | <leader>eY Copy absolute path",
        "  <leader>er  Fuzzy-pick registers (mini.extra)",
        "",
        "MINI.SURROUND (configured in pack.lua):",
        "  saiw\"       Surround inner word with \"...\" (visual: sa\")",
        "  sd\"         Delete surrounding quotes",
        "  sr\"'        Replace surrounding \" with '",
        "  sf / sF     Find surrounding right / left",
        "  sh          Highlight surrounding",
        "",
        "MINI.AI TEXTOBJECTS:",
        "  af / if     Around / inside function call",
        "  aa / ia     Around / inside argument",
        "  ab / ib     Around / inside any bracket () [] {}",
        "  aq / iq     Around / inside any quote ' \" `",
        "  aI / iI     Around / inside indent block (mini.extra)",
        "  aB / iB     Whole buffer (mini.extra)",
        "  aD / iD     Diagnostic (mini.extra)",
        "  aN / iN     Number (mini.extra)",
        "  g[ / g]     Jump to left / right edge of textobject",
        "",
        "BLOCK NAVIGATION (built-in):",
        "  [[ / ]]     Previous / next top-level '{' at column 0",
        "  [m / ]m     Previous / next method/function start",
        "  [{ / ]}     Unmatched '{' / '}'",
    }

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].bufhidden = "wipe"
    vim.bo[buf].modifiable = false
    vim.bo[buf].filetype = "markdown"

    vim.cmd("botright split")
    vim.api.nvim_win_set_buf(0, buf)
    vim.api.nvim_win_set_height(0, math.min(#lines + 2, 26))
    vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = buf, silent = true, desc = "Close editing guide" })
end

local function create_commands()
    vim.api.nvim_create_user_command("Reindent", M.reindent_buffer, { desc = "Reindent entire buffer" })
    vim.api.nvim_create_user_command("TrimWhitespace", M.trim_whitespace, { desc = "Remove trailing whitespace" })
    vim.api.nvim_create_user_command("EditingGuide", M.show_guide, { desc = "Show macro, mark & surround cheatsheet" })
end

local function create_keymaps()
    -- Visual J/K already exist in lua/keymaps.lua; add only missing Normal-mode line movement.
    vim.keymap.set("n", "<A-j>", "<cmd>m .+1<CR>==", { desc = "Move current line down" })
    vim.keymap.set("n", "<A-k>", "<cmd>m .-2<CR>==", { desc = "Move current line up" })

    vim.keymap.set("n", "<leader>ei", M.reindent_buffer, { desc = "Reindent entire buffer" })
    vim.keymap.set("n", "<leader>e=", "mz=ip`z", { desc = "Reindent current paragraph" })
    vim.keymap.set("n", "<leader>ew", M.trim_whitespace, { desc = "Trim trailing whitespace" })
    vim.keymap.set("n", "<leader>eb", M.select_code_block, { desc = "Select current code/indent block" })
    vim.keymap.set("n", "<leader>ey", function()
        M.copy_path("relative")
    end, { desc = "Copy relative file path" })
    vim.keymap.set("n", "<leader>eY", function()
        M.copy_path("absolute")
    end, { desc = "Copy absolute file path" })
    vim.keymap.set("n", "<leader>ef", function()
        M.copy_path("filename")
    end, { desc = "Copy file name" })
    vim.keymap.set("n", "<leader>er", M.pick_registers, { desc = "Pick registers" })
    vim.keymap.set("n", "<leader>em", M.pick_marks, { desc = "Pick marks" })
    vim.keymap.set("n", "<leader>eh", M.show_guide, { desc = "Show editing workflow guide" })
end

--- Setup editing module.
---@param opts table|nil
function M.setup(opts)
    M.config = vim.tbl_deep_extend("force", M.config, opts or {})
    if state.initialized then
        return M
    end
    setup_ai()
    setup_pairs()
    create_commands()
    if M.config.keymaps then
        create_keymaps()
    end
    state.initialized = true
end

return M
