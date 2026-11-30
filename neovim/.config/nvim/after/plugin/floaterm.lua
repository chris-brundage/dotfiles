local function get_dir(path)
  local target_dir
  if vim.fn.isdirectory(path) == 1 then
    target_dir = vim.fn.fnamemodify(path, ':p')
  elseif vim.fn.filereadable(path) == 1 then
    target_dir = vim.fn.fnamemodify(path, ':p:h')
  else
    target_dir = vim.fn.fnamemodify(vim.fn.getcwd(), ':p')
  end

  -- Normalize paths (remove trailing slashes) to compare reliably
  local clean_target = vim.fs.normalize(target_dir)

  -- Make it so we don't have to cd a bunch when doing stuff with terragrunt
  local repo_root = vim.fs.normalize(vim.fn.expand('$HOME/src/mf-terragrunt'))

  -- Check if the file's directory is inside $HOME/src/mf-terragrunt
  local dir
  if vim.startswith(clean_target, repo_root .. '/') then
    dir = target_dir
  else
    dir = vim.fn.fnamemodify(vim.fn.getcwd(), ':p')
  end

  dir = vim.fn.fnamemodify(dir, ':~')
  dir = vim.fn.escape(dir, ' %#|"')
  return dir
end

-- Open floaterm with cwd set to the current buffer's directory, unless we're not doing terragrunt stuff
vim.keymap.set('n', '<leader>tt', function()
  local is_loaded = vim.fn.exists('*floaterm#buflist#curr') == 1
  if not is_loaded or vim.fn['floaterm#buflist#curr']() == -1 then
    local dir = get_dir(vim.fn.expand('%'))
    vim.cmd('FloatermNew --cwd=' .. dir)
  else
    vim.cmd('FloatermToggle')
  end
end, { silent = true, desc = 'Toggle or open Floaterm in current dir' })

vim.keymap.set('t', '<leader>tt', '<C-\\><C-n><Cmd>FloatermToggle<CR>', {
  silent = true,
  desc = 'Toggle Floaterm from terminal mode',
})

vim.g.floaterm_height = 0.95
vim.g.floaterm_width = 0.95

-- Termsize sets 140x50
-- Termsize 140 sets width to 140
-- Termsize 140 50 sets 140x50
vim.api.nvim_create_user_command('Termsize', function(opts)
  local args = vim.split(opts.args, '%s+', { trimempty = true })
  local width = args[1] or '140'
  local height = args[2] or '50'
  vim.cmd('FloatermUpdate --width=' .. width .. ' --height=' .. height)
end, { nargs = '*' })

vim.keymap.set('n', '<leader>ts', '<cmd>Termsize<cr>', { desc = 'Resize Floaterm' })
