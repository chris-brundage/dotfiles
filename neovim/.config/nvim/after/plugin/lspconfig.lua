local shellcheck_args = {
  'add-default-case',
  'check-set-e-suppressed',
  'check-unassigned-uppercase',
  'deprecate-which',
  'quote-safe-variables',
  'require-double-brackets',
  'require-variable-braces',
}

local on_attach = function(_, bufnr)
  local nmap = function(keys, func, desc)
    if desc then
      desc = 'LSP: ' .. desc
    end

    vim.keymap.set('n', keys, func, { buffer = bufnr, desc = desc })
  end

  local builtin = require('telescope.builtin')

  nmap('<leader>rn', vim.lsp.buf.rename, '[R]e[n]ame')
  nmap('<leader>ca', vim.lsp.buf.code_action, '[C]ode [A]ction')

  nmap('gd', vim.lsp.buf.definition, '[G]oto [D]efinition')
  nmap('gr', require('telescope.builtin').lsp_references, '[G]oto [R]eferences')
  nmap('gI', vim.lsp.buf.implementation, '[G]oto [I]mplementation')
  nmap('god', builtin.diagnostics, '[G][O]to [D]iagnostics')
  nmap('<leader>D', vim.lsp.buf.type_definition, 'Type [D]efinition')
  nmap('<leader>ds', require('telescope.builtin').lsp_document_symbols, '[D]ocument [S]ymbols')
  nmap('<leader>ws', require('telescope.builtin').lsp_dynamic_workspace_symbols, '[W]orkspace [S]ymbols')

  -- See `:help K` for why this keymap
  nmap('K', vim.lsp.buf.hover, 'Hover Documentation')
  nmap('<C-k>', vim.lsp.buf.signature_help, 'Signature Documentation')

  -- Lesser used LSP functionality
  nmap('gD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
  nmap('<leader>wa', vim.lsp.buf.add_workspace_folder, '[W]orkspace [A]dd Folder')
  nmap('<leader>wr', vim.lsp.buf.remove_workspace_folder, '[W]orkspace [R]emove Folder')
  nmap('<leader>wl', function()
    print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
  end, '[W]orkspace [L]ist Folders')

  nmap('<leader>ff', function()
    require('conform').format({ lsp_fallback = true, timeout_ms = 60000, async = false })
  end, 'Format Code')

  -- Create a command `:Format` local to the LSP buffer
  vim.api.nvim_buf_create_user_command(bufnr, 'Format', function(_)
    require('conform').format({ lsp_fallback = true, timeout_ms = 60000, async = false })
  end, { desc = 'Format current buffer with LSP' })
end

-- nvim-cmp supports additional completion capabilities, so broadcast that to servers
local capabilities = vim.lsp.protocol.make_client_capabilities()
capabilities = require('cmp_nvim_lsp').default_capabilities(capabilities)

local null_ls = require('null-ls')
null_ls.setup {
  on_attach = on_attach,
  sources = {
    null_ls.builtins.formatting.gofmt,
    null_ls.builtins.formatting.goimports,
    null_ls.builtins.diagnostics.yamllint,
    null_ls.builtins.formatting.yamlfmt.with({
      extra_args = { '--formatter', 'include_document_start=true,retain_line_breaks=true' }
    }),
  },
  capabilities = capabilities,
}

local python_utils = require('cbrundage.util.python')

-- Setup neovim lua configuration
require('neodev').setup()

require('mason').setup()
-- Ensure the servers above are installed
local mason_lspconfig = require 'mason-lspconfig'

mason_lspconfig.setup {
  automatic_enable = true,
  ensure_installed = {
    'bashls',
    'clangd',
    'docker_compose_language_service',
    'dockerls',
    'efm',
    'gopls',
    'lua_ls',
    'jsonls',
    'phpactor',
    'terraformls',
    'terragrunt_ls',
    'tflint',
    'sqlls',
    'yamlls',
    'ruff',
    'ansiblels',
    'jinja_lsp',
    'pyright'
  }
}

require('mason-tool-installer').setup {
  ensure_installed = {
    'goimports',
    'jq',
    'tflint',
    'yamllint',
    'sqlfluff',
    'debugpy',
    'ansible-lint',
    'nomad',
    'luacheck',
    'checkmake',
    'mbake'
  }
}

--
-- Global LSP configs along with non-default settings for specific LSPs
--
vim.lsp.config('*', {
  on_attach = on_attach,
  capabilities = capabilities
})

vim.lsp.config('bashls', {
  filetypes = { 'sh', 'zsh' },
})

vim.lsp.config('efm', {
  filetypes = { 'sh' },
  settings = {
    documentFormatting = true,
    languages = {
      sh = {
        {
          lintCommand = string.format('shellcheck -f gcc -x -o %s -', table.concat(shellcheck_args, ',')),
          lintSource = 'shellcheck',
          lintIgnoreExitCode = true,
          lintStdin = true,
          lintFormats = {
            '%f:%l:%c: %trror: %m',
            '%f:%l:%c: %tarning: %m',
            '%f:%l:%c: %tote: %m',
          },
        },
        {
          formatCommand = 'shfmt -i 4 -filename "${INPUT}" -',
          formatStdin = true,
        },
      },
    },
  }
})

vim.lsp.config('lua_ls', {
  settings = {
    Lua = {
      workspace = { checkThirdParty = false },
      telemetry = { enable = false },
    },
  }
})

vim.lsp.config('pyright', {
  before_init = function(_, config)
    vim.notify(vim.inspect(config.root_dir))
    config.settings.python.pythonPath = python_utils.get_python_path(config.root_dir)
  end,
  settings = {
    pyright = {
      disableOrganizeImports = true,
      analysis = {
        typeCheckingMode = "basic",
        reportMissingTypeStubs = false,
        ignore = { '*' },
        diagnosticSeverityOverrides = {
          reportUnusedImport = false,
          reportUnusedVariable = false,
          -- reportMissingTypeStubs = false,
        }
      },
    },
  }
})

vim.lsp.config('ruff', {
  init_options = {
    settings = {
      configuration = {
        format = {
          ["quote-style"] = "double"
        }
      }
    }
  }
})

vim.lsp.config('terraformls', {
  filetypes = { 'terraform', 'hcl' },
  experimentalFeatures = {
    prefillRequiredFields = true
  }
})

vim.lsp.config('terragrunt_ls', {
  filetypes = { 'terragrunt' },
  experimentalFeatures = {
    prefillRequiredFields = true
  }
})

vim.api.nvim_create_autocmd('BufWritePre', {
  pattern = '*.py',
  callback = function()
    vim.lsp.buf.code_action({
      context = { only = { "source.organizeImports" } },
      apply = true
    })
  end
})

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup('lsp_attach_disable_ruff_hover', { clear = true }),
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if client == nil then
      return
    end
    if client.name == 'ruff' then
      -- Disable hover in favor of Pyright
      client.server_capabilities.hoverProvider = false
    end
  end,
  desc = 'LSP: Disable hover capability from Ruff',
})

-- Fun with ansible-ls since we use poetry at work
vim.lsp.config('ansiblels', {
  before_init = function(_, config)
    config.settings.ansible.python.interpreterPath = python_utils.get_python_path(config.root_dir)
  end,
  settings = {
    ansible = {
      python = {
        interpreterPath = python_utils.get_python_path(),
      },
      ansible = {
        path = 'ansible',
      },
      validation = {
        enabled = true,
        lint = {
          enabled = true,
          path = 'ansible-lint',
        },
      },
    },
  },
})
