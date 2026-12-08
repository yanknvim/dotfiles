-- vim.pack で管理しているプラグインの一覧と操作をフローティングウィンドウで提供する
local M = {}

local api = vim.api
local ns = api.nvim_create_namespace("packui")
local FOOTER = " ● active  ○ inactive   u update  U update all  d delete  q close "

---@type { bufnr: integer?, win: integer?, data: vim.pack.PlugData[] }
local ui = { bufnr = nil, win = nil, data = {} }

local function reset()
    ui.bufnr, ui.win, ui.data = nil, nil, {}
end

local function close()
    if ui.win and api.nvim_win_is_valid(ui.win) then
        api.nvim_win_close(ui.win, true)
    end
    reset()
end

---@return vim.pack.PlugData[]?
local function fetch()
    local ok, data = pcall(vim.pack.get, nil, { info = false })
    if not ok then
        vim.notify(("vim.pack: %s"):format(tostring(data)), vim.log.levels.ERROR)
        return nil
    end
    table.sort(data, function(a, b)
        return a.spec.name < b.spec.name
    end)
    return data
end

---@param data vim.pack.PlugData[]
---@return string[] lines, integer inactive
local function build(data)
    if #data == 0 then
        return { "No plugins are managed by vim.pack" }, 0
    end

    local name_width = 0
    for _, p in ipairs(data) do
        name_width = math.max(name_width, api.nvim_strwidth(p.spec.name))
    end

    local lines, inactive = {}, 0
    for i, p in ipairs(data) do
        if not p.active then
            inactive = inactive + 1
        end
        local pad = name_width - api.nvim_strwidth(p.spec.name)
        lines[i] = ("%s %s%s  %-7s  %s"):format(
            p.active and "●" or "○",
            p.spec.name,
            string.rep(" ", pad),
            (p.rev or ""):sub(1, 7),
            p.spec.src or ""
        )
    end
    return lines, inactive
end

---@param lines string[]
---@param total integer
---@param inactive integer
local function win_config(lines, total, inactive)
    local title = inactive > 0
            and (" vim.pack: %d plugins (%d inactive) "):format(total, inactive)
        or (" vim.pack: %d plugins "):format(total)

    local width = math.max(api.nvim_strwidth(title), api.nvim_strwidth(FOOTER))
    for _, line in ipairs(lines) do
        width = math.max(width, api.nvim_strwidth(line) + 2)
    end
    width = math.min(width, math.max(vim.o.columns - 4, 20))

    local max_height = math.max(vim.o.lines - 6, 5)
    local height = math.min(math.max(#lines, math.floor(max_height * 0.6)), max_height)

    return {
        relative = "editor",
        style = "minimal",
        border = "rounded",
        title = title,
        title_pos = "center",
        footer = FOOTER,
        footer_pos = "center",
        width = width,
        height = height,
        row = math.max(math.floor((vim.o.lines - height) / 2) - 1, 0),
        col = math.max(math.floor((vim.o.columns - width) / 2), 0),
    }
end

---@param data? vim.pack.PlugData[]
local function render(data)
    if not (ui.bufnr and api.nvim_buf_is_valid(ui.bufnr)) then
        return
    end
    data = data or fetch()
    if not data then
        return
    end
    ui.data = data

    local lines, inactive = build(data)
    vim.bo[ui.bufnr].modifiable = true
    api.nvim_buf_set_lines(ui.bufnr, 0, -1, false, lines)
    vim.bo[ui.bufnr].modifiable = false

    api.nvim_buf_clear_namespace(ui.bufnr, ns, 0, -1)
    for i, p in ipairs(data) do
        if not p.active then
            api.nvim_buf_set_extmark(ui.bufnr, ns, i - 1, 0, { line_hl_group = "Comment" })
        end
    end

    if ui.win and api.nvim_win_is_valid(ui.win) then
        api.nvim_win_set_config(ui.win, win_config(lines, #data, inactive))
        local row = api.nvim_win_get_cursor(ui.win)[1]
        if row > #lines then
            api.nvim_win_set_cursor(ui.win, { #lines, 0 })
        end
    end
end

---@return vim.pack.PlugData?
local function selected()
    if not (ui.win and api.nvim_win_is_valid(ui.win)) then
        return nil
    end
    return ui.data[api.nvim_win_get_cursor(ui.win)[1]]
end

---@param names? string[]
local function update(names)
    if not names and vim.fn.confirm("Update all plugins?", "&Yes\n&No", 2) ~= 1 then
        return
    end
    local ok, err = pcall(vim.pack.update, names, { force = true })
    if not ok then
        vim.notify(("vim.pack: %s"):format(tostring(err)), vim.log.levels.ERROR)
    end
    render()
end

local function delete_selected()
    local plugin = selected()
    if not plugin then
        return
    end

    local name = plugin.spec.name
    local prompt = plugin.active
            and ("Delete active plugin %q? (reinstalled at next start)"):format(name)
        or ("Delete plugin %q from disk?"):format(name)
    if vim.fn.confirm(prompt, "&Yes\n&No", 2, "Warning") ~= 1 then
        return
    end

    local ok, err = pcall(vim.pack.del, { name }, { force = true })
    if not ok then
        vim.notify(("vim.pack: %s"):format(tostring(err)), vim.log.levels.ERROR)
    end
    render()
end

function M.open()
    if ui.win and api.nvim_win_is_valid(ui.win) then
        api.nvim_set_current_win(ui.win)
        render()
        return
    end

    local data = fetch()
    if not data then
        return
    end

    local bufnr = api.nvim_create_buf(false, true)
    vim.bo[bufnr].filetype = "packui"
    vim.bo[bufnr].bufhidden = "wipe"
    vim.bo[bufnr].modifiable = false

    ui.bufnr = bufnr
    ui.win = api.nvim_open_win(bufnr, true, win_config({}, 0, 0))
    vim.wo[ui.win].cursorline = true
    render(data)

    -- フォーカス離脱で閉じ、バッファ破棄時に状態をリセットする
    api.nvim_create_autocmd("WinLeave", {
        buffer = bufnr,
        desc = "PackUI: Close on focus loss",
        callback = function()
            vim.schedule(function()
                if ui.win and api.nvim_win_is_valid(ui.win) and api.nvim_get_current_win() ~= ui.win then
                    close()
                end
            end)
        end,
    })
    api.nvim_create_autocmd("BufWipeout", {
        buffer = bufnr,
        desc = "PackUI: Reset state",
        callback = reset,
    })

    local function map(lhs, fn, desc)
        vim.keymap.set("n", lhs, fn, { buffer = bufnr, silent = true, nowait = true, desc = desc })
    end
    map("q", close, "PackUI: Close")
    map("<Esc>", close, "PackUI: Close")
    map("u", function()
        local plugin = selected()
        if plugin then
            update({ plugin.spec.name })
        end
    end, "PackUI: Update selected plugin")
    map("U", function()
        update(nil)
    end, "PackUI: Update all plugins")
    map("d", delete_selected, "PackUI: Delete selected plugin")
end

api.nvim_create_user_command("PackUI", M.open, { desc = "PackUI: Open vim.pack plugin list" })

return M
