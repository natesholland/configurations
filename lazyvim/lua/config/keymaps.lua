-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

vim.keymap.set("n", "<leader>fy", function()
  local file = vim.api.nvim_buf_get_name(0)
  if file == "" or vim.bo.buftype ~= "" then
    vim.notify("The current buffer has no file path", vim.log.levels.WARN)
    return
  end

  local dir = vim.g.lazyvim_startup_cwd
  local parts = {}
  local path = vim.fs.relpath(dir, file)
  -- Walk up to a common ancestor when the file is outside the startup directory.
  while not path do
    local parent = vim.fs.dirname(dir)
    if not parent or parent == dir then
      vim.notify("Cannot make this file path relative to the startup directory", vim.log.levels.WARN)
      return
    end
    dir = parent
    parts[#parts + 1] = ".."
    path = vim.fs.relpath(dir, file)
  end
  if path ~= "." or #parts == 0 then
    parts[#parts + 1] = path
  end

  local relative_path = table.concat(parts, "/")
  vim.fn.setreg("+", relative_path, "v")
  vim.notify("Copied relative path: " .. relative_path)
end, { desc = "Copy File Path Relative to Startup Directory" })
