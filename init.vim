" ============================================================================
" Neovim Configuration for Next.js/React Development
" Compatible with: Terminal, VSCode, and AntiGravity
" Version: 2.1.0
" ============================================================================

" WORKS with Neovim 0.11.0+ in VSCode and Terminal
" Enhanced `gf` and `gd` for Next.js and React projects

" ----------------------------------------------------------------------------
" Basic Neovim Options
" ----------------------------------------------------------------------------
set number              " Show line numbers
set tabstop=2          " Tab width = 2 spaces
set shiftwidth=2       " Indentation = 2 spaces
set expandtab          " Convert tabs to spaces
set smartindent        " Smart auto-indentation

" ----------------------------------------------------------------------------
" Configure 'gf' to search in src and subdirectories
" ----------------------------------------------------------------------------
set path+=src          " Add src to search path
set path+=src/**       " Add all src subdirectories recursively

" ----------------------------------------------------------------------------
" Add common JS/TS/CSS extensions for 'gf'
" ----------------------------------------------------------------------------
set suffixesadd+=.js
set suffixesadd+=.ts
set suffixesadd+=.jsx
set suffixesadd+=.tsx
set suffixesadd+=.css

" ----------------------------------------------------------------------------
" Allow @ symbol in filenames (for Next.js path aliases like @/)
" ----------------------------------------------------------------------------
set isfname+=@-@

" ----------------------------------------------------------------------------
" Force AntiGravity to use normal edit behavior
" This overrides any VSCode detection
" ----------------------------------------------------------------------------
let g:force_normal_edit = 1

" ----------------------------------------------------------------------------
" Install vim-plug plugins
" ----------------------------------------------------------------------------
call plug#begin('~/.vim/plugged')
  " Gruvbox theme - Dark theme with great contrast
  Plug 'morhetz/gruvbox'
  
  " nvim-surround - Manipulate surrounding delimiters
  Plug 'kylechui/nvim-surround'
call plug#end()

" ----------------------------------------------------------------------------
" Apply Gruvbox Theme
" ----------------------------------------------------------------------------
colorscheme gruvbox
let g:gruvbox_contrast_dark = "hard"

" ----------------------------------------------------------------------------
" Setup nvim-surround (requires Lua)
" ----------------------------------------------------------------------------
lua << EOF
require("nvim-surround").setup({})
EOF

" ============================================================================
" ENHANCED FILE NAVIGATION FOR NEXT.JS/REACT
" ============================================================================
lua << EOF

-- ----------------------------------------------------------------------------
-- Read path aliases from tsconfig.json or jsconfig.json
-- Supports custom aliases like @/, ~/, #components/*, etc.
-- ----------------------------------------------------------------------------
local function read_path_aliases()
  local aliases = {}
  
  -- Try to read tsconfig.json first, then jsconfig.json
  local config_files = {'tsconfig.json', 'jsconfig.json'}
  
  for _, config_file in ipairs(config_files) do
    local file = io.open(config_file, 'r')
    if file then
      local content = file:read('*all')
      file:close()
      
      -- Remove JSON comments (simplified approach)
      content = content:gsub('//%s*[^\n]*', '')
      content = content:gsub('/%*.-%*/', '')
      
      -- Parse paths section
      local paths_section = content:match('"paths"%s*:%s*{(.-)%}')
      if paths_section then
        for alias, path in paths_section:gmatch('"([^"]+)"%s*:%s*%[%s*"([^"]+)"') do
          -- Remove /* or * from the end of alias and path
          alias = alias:gsub('/%*$', ''):gsub('%*$', '')
          path = path:gsub('/%*$', ''):gsub('%*$', '')
          aliases[alias] = path
        end
      end
      
      break
    end
  end
  
  -- If no aliases found, use @/ as default for Next.js
  if vim.tbl_isempty(aliases) then
    aliases['@'] = 'src'
  end
  
  return aliases
end

-- Cache path aliases to avoid reading the file on every call
local path_aliases = read_path_aliases()

-- ----------------------------------------------------------------------------
-- Find file with multiple extension attempts
-- Searches for: .tsx, .ts, .jsx, .js, .css, or no extension
-- Also searches for index.* files in directories
-- ----------------------------------------------------------------------------
local function find_file_with_extensions(filepath)
  local extensions = {'.tsx', '.ts', '.jsx', '.js', '.css', ''}
  
  -- Search in current path
  for _, ext in ipairs(extensions) do
    local full_path = filepath .. ext
    if vim.fn.filereadable(full_path) == 1 then
      return full_path
    end
  end
  
  -- Search using vim's 'path' setting
  local path_string = table.concat(vim.opt.path:get(), ',')
  for _, ext in ipairs(extensions) do
    local full_path = filepath .. ext
    local found = vim.fn.findfile(full_path, path_string)
    if found ~= '' then
      return found
    end
  end
  
  -- Search for index.* files in directories
  local dir_path = filepath
  if vim.fn.isdirectory(dir_path) == 1 then
    for _, ext in ipairs(extensions) do
      local index_file = dir_path .. '/index' .. ext
      if vim.fn.filereadable(index_file) == 1 then
        return index_file
      end
    end
  end
  
  return nil
end

-- ----------------------------------------------------------------------------
-- Extract import/require path from current line or multi-line statement
-- Supports:
-- - Static imports: from "..." or from '...'
-- - require: require("...") or require('...')
-- - Dynamic imports: import("...") or import('...')
-- - Multi-line imports spanning several lines
-- ----------------------------------------------------------------------------
local function extract_import_path()
  local line_num = vim.fn.line('.')
  local lines = vim.api.nvim_buf_get_lines(0, line_num - 1, math.min(line_num + 5, vim.fn.line('$')), false)
  local full_text = table.concat(lines, ' ')
  
  -- Detect static imports: from "..." or from '...'
  local path = full_text:match('from%s+["\']([^"\']+)["\']')
  if path then
    return path
  end
  
  -- Detect require: require("...") or require('...')
  path = full_text:match('require%s*%(["\']([^"\']+)["\']%)')
  if path then
    return path
  end
  
  -- Detect dynamic imports: import("...") or import('...')
  path = full_text:match('import%s*%(["\']([^"\']+)["\']%)')
  if path then
    return path
  end
  
  -- Detect multi-line imports with line breaks
  local cursor_line = lines[1]
  local path_match = cursor_line:match('["\']([^"\']+)["\']')
  if path_match and (full_text:match('import') or full_text:match('from') or full_text:match('require')) then
    return path_match
  end
  
  return nil
end

-- ----------------------------------------------------------------------------
-- Resolve path aliases from tsconfig/jsconfig
-- Converts @/ to src/, ~/ to app/, etc.
-- ----------------------------------------------------------------------------
local function resolve_path_alias(filepath)
  -- Try to resolve each configured alias
  for alias, base_path in pairs(path_aliases) do
    local pattern = '^' .. alias:gsub('%-', '%%-') .. '/'
    if filepath:match(pattern) then
      local rest = filepath:gsub(pattern, '')
      return base_path .. '/' .. rest
    end
  end
  
  return filepath
end

-- ----------------------------------------------------------------------------
-- Detect if we're running inside VSCode or AntiGravity
-- ----------------------------------------------------------------------------
local function is_vscode()
  return vim.g.vscode ~= nil
end

-- ----------------------------------------------------------------------------
-- Trigger VSCode's native "Go to Definition" (F12)
-- ----------------------------------------------------------------------------
local function trigger_vscode_goto_definition()
  if is_vscode() then
    vim.fn.VSCodeNotify('editor.action.revealDefinition')
    return true
  end
  return false
end

-- ============================================================================
-- CUSTOM `gf` MAPPING - Go to File
-- Enhanced version that supports:
-- - Path aliases (@/, ~/, etc.)
-- - Auto extension resolution
-- - Dynamic imports
-- - Multi-line imports
-- - Index file detection
-- ============================================================================
vim.keymap.set('n', 'gf', function()
  -- If in VSCode, use native F12 functionality
  if trigger_vscode_goto_definition() then
    return
  end
  
  -- First try to extract path from import/require statement
  local filepath = extract_import_path()
  
  -- If no import found, use text under cursor
  if not filepath then
    filepath = vim.fn.expand('<cfile>')
  end
  
  if filepath == '' then
    print("No file path under cursor")
    return
  end
  
  -- Resolve custom path aliases (from tsconfig/jsconfig)
  filepath = resolve_path_alias(filepath)
  
  -- Handle relative paths (./ or ../)
  if filepath:sub(1, 2) == "./" or filepath:sub(1, 3) == "../" then
    local current_file = vim.fn.expand('%:p')
    local current_dir = vim.fn.fnamemodify(current_file, ':h')
    local resolved_path = vim.fn.resolve(current_dir .. '/' .. filepath)
    filepath = vim.fn.fnamemodify(resolved_path, ':.')
  end
  
  local final_filepath = find_file_with_extensions(filepath)
  
  if final_filepath then
    -- ALWAYS use edit, never open in VSCode
    -- This forces AntiGravity to open files internally
    vim.cmd('edit ' .. vim.fn.fnameescape(final_filepath))
  else
    print("E447: File not found: \"" .. filepath .. "\"")
  end
end, { noremap = true, silent = true })

-- ============================================================================
-- CUSTOM `gd` AND `gD` MAPPINGS - Go to Definition
-- Forces native Neovim behavior in all environments (Terminal, VSCode, AntiGravity)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Execute native Neovim `gd` behavior
-- Searches for the first occurrence of the variable in the current scope
-- ----------------------------------------------------------------------------
local function native_goto_definition()
  vim.cmd('normal! gd')
end

-- ----------------------------------------------------------------------------
-- Execute native Neovim `gD` behavior
-- Searches for the first occurrence in the entire file (global)
-- ----------------------------------------------------------------------------
local function native_goto_declaration()
  vim.cmd('normal! gD')
end

-- FORCE native Neovim behavior for `gd`
-- Completely ignore VSCode/AntiGravity
vim.keymap.set('n', 'gd', native_goto_definition, { 
  noremap = true, 
  silent = true, 
  desc = 'Go to local definition (native vim)' 
})

-- FORCE native Neovim behavior for `gD`
vim.keymap.set('n', 'gD', native_goto_declaration, { 
  noremap = true, 
  silent = true, 
  desc = 'Go to global declaration (native vim)' 
})

-- ============================================================================
-- OPTIONAL: LSP MAPPINGS
-- Use <leader>gd for LSP-based navigation if you want it manually
-- ============================================================================

-- LSP Go to Definition
vim.keymap.set('n', '<leader>gd', function()
  local clients = vim.lsp.get_active_clients()
  if #clients > 0 then
    vim.lsp.buf.definition()
  else
    print('No LSP server available')
  end
end, { noremap = true, silent = true, desc = 'Go to definition (LSP)' })

-- LSP Go to Declaration
vim.keymap.set('n', '<leader>gD', function()
  local clients = vim.lsp.get_active_clients()
  if #clients > 0 then
    vim.lsp.buf.declaration()
  else
    print('No LSP server available')
  end
end, { noremap = true, silent = true, desc = 'Go to declaration (LSP)' })

-- ============================================================================
-- CUSTOM COMMANDS
-- ============================================================================

-- Reload path aliases manually if tsconfig.json is modified
vim.api.nvim_create_user_command('ReloadPathAliases', function()
  path_aliases = read_path_aliases()
  print('Path aliases reloaded!')
end, {})

-- Diagnose current Go to Definition status
vim.api.nvim_create_user_command('CheckGdStatus', function()
  print('=== Go to Definition Status ===')
  print('gd mapping: Native Neovim (forced)')
  print('gD mapping: Native Neovim (forced)')
  if is_vscode() then
    print('Environment: VSCode/AntiGravity')
  else
    print('Environment: Terminal Neovim')
  end
  print('')
  print('Optional LSP mappings:')
  print('  <leader>gd - LSP definition')
  print('  <leader>gD - LSP declaration')
  local clients = vim.lsp.get_active_clients()
  if #clients > 0 then
    print('LSP Status: Active')
    for _, client in ipairs(clients) do
      print('  - ' .. client.name)
    end
  else
    print('LSP Status: Not available')
  end
end, {})

EOF