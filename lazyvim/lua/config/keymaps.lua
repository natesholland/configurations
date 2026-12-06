-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

local function get_current_file_path()
  local file = vim.api.nvim_buf_get_name(0)
  if file == "" or vim.bo.buftype ~= "" then
    vim.notify("The current buffer has no file path", vim.log.levels.WARN)
    return nil
  end
  return file
end

local function copy_path(path, label)
  vim.fn.setreg("+", path, "v")
  vim.notify("Copied " .. label .. ": " .. path)
end

vim.keymap.set("n", "<leader>fy", function()
  local file = get_current_file_path()
  if not file then
    return
  end

  local dir = vim.fn.getcwd()
  local parts = {}
  local path = vim.fs.relpath(dir, file)
  -- Walk up to a common ancestor when the file is outside the working directory.
  while not path do
    local parent = vim.fs.dirname(dir)
    if not parent or parent == dir then
      vim.notify("Cannot make this file path relative to the working directory", vim.log.levels.WARN)
      return
    end
    dir = parent
    parts[#parts + 1] = ".."
    path = vim.fs.relpath(dir, file)
  end
  if path ~= "." or #parts == 0 then
    parts[#parts + 1] = path
  end

  copy_path(table.concat(parts, "/"), "relative path")
end, { desc = "Copy File Path Relative to Working Directory" })

vim.keymap.set("n", "<leader>fY", function()
  local file = get_current_file_path()
  if not file then
    return
  end

  copy_path(vim.fn.fnamemodify(file, ":p"), "absolute path")
end, { desc = "Copy Absolute File Path" })

local navigation_request = 0

vim.keymap.set("n", "<Plug>(OptionClickLspNavigation)", function()
  navigation_request = navigation_request + 1
  local request = navigation_request
  local win = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_get_current_buf()
  local name = vim.api.nvim_buf_get_name(buf)
  local tick = vim.api.nvim_buf_get_changedtick(buf)
  local row, byte = unpack(vim.api.nvim_win_get_cursor(win))
  local col = byte + 1 -- The LSP list uses one-based byte columns, just like quickfix.

  vim.lsp.buf.definition({
    on_list = function(list)
      -- Don't navigate from a stale response if the user moved on after the click.
      if request ~= navigation_request or win ~= vim.api.nvim_get_current_win() or buf ~= vim.api.nvim_get_current_buf() then
        return
      end
      local cursor = vim.api.nvim_win_get_cursor(win)
      if cursor[1] ~= row or cursor[2] ~= byte or vim.api.nvim_buf_get_changedtick(buf) ~= tick then
        return
      end

      local seen, definitions = {}, {}
      for _, item in ipairs(list.items) do
        local end_row = item.end_lnum or item.lnum
        local end_col = item.end_col or item.col
        local at_start = row == item.lnum and col == item.col
        local in_range = (row > item.lnum or (row == item.lnum and col >= item.col))
          and (row < end_row or (row == end_row and col < end_col))
        if item.filename == name and (at_start or in_range) then
          if Snacks and Snacks.picker then
            Snacks.picker.lsp_references({ include_declaration = false, include_current = true, auto_confirm = false })
          else
            vim.lsp.buf.references({ includeDeclaration = false })
          end
          return
        end

        local key = vim.inspect({ item.filename, item.lnum, item.col })
        if not seen[key] then
          seen[key] = true
          definitions[#definitions + 1] = item
        end
      end

      if #definitions == 1 then
        local item = definitions[1]
        local pos = { line = item.lnum - 1, character = item.col - 1 }
        local location = item.user_data
        vim.lsp.util.show_document({
          uri = location.uri or location.targetUri,
          range = { start = pos, ["end"] = pos },
        }, "utf-8", { reuse_win = true })
      elseif #definitions > 1 then
        list.items = definitions
        list.title = "LSP Definitions"
        vim.fn.setqflist({}, " ", list)
        vim.cmd.copen()
      end
    end,
  })
end)

-- Let Neovim position the cursor (including switching windows) before the LSP request.
vim.keymap.set("n", "<A-LeftMouse>", "<LeftMouse><Plug>(OptionClickLspNavigation)", {
  desc = "Option+Click: Definition or References",
})
