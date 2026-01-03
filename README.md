<div align="center">
    <a href="https://github.com/rudy-rojas/neovim-enhanced-gf/blob/main/LICENSE.txt"><img alt="GitHub license" src="https://img.shields.io/github/license/rudy-rojas/neovim-enhanced-gf?color=ff69b4&style=for-the-badge"></a>
    <a href="https://github.com/rudy-rojas/neovim-enhanced-gf/stargazers"><img alt="GitHub stars" src="https://img.shields.io/github/stars/rudy-rojas/neovim-enhanced-gf?color=yellow&label=Project%20Stars&style=for-the-badge"></a>
</div>
<br>

# Neovim enhanced `gf`, `gd`

Enhanced `gf` and `gd` navigation for Next.js/React projects in Neovim, VSCode, and AntiGravity.

## Features

- ✅ Smart path alias resolution (@/, ~/, etc.)
- ✅ Auto-extension detection (.tsx, .ts, .jsx, .js, .css)
- ✅ Dynamic import support
- ✅ Multi-line import handling
- ✅ Consistent `gd` behavior across all environments

## Requirements

- **Neovim** 0.11.0 or higher
- **vim-plug** (plugin manager)
- **VSCode Neovim** extension by asvetliakov (only for VSCode/AntiGravity users)
  - Install from: [VSCode Marketplace](https://marketplace.visualstudio.com/items?itemName=asvetliakov.vscode-neovim)

## Installation

1. **Install Neovim** (if not already installed):
   ```bash
   # macOS
   brew install neovim
   
   # Linux
   sudo apt install neovim
   
   # Windows
   choco install neovim
   ```

2. **Install vim-plug** (if not already installed):
   ```bash
   sh -c 'curl -fLo "${XDG_DATA_HOME:-$HOME/.local/share}"/nvim/site/autoload/plug.vim --create-dirs \
          https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim'
   ```

3. **Copy the configuration**:
   ```bash
   # Backup your existing config (if any)
   mv ~/.config/nvim/init.vim ~/.config/nvim/init.vim.backup
   
   # Copy this init.vim to your Neovim config directory
   cp init.vim ~/.config/nvim/init.vim
   ```

4. **Install plugins**:
   ```vim
   # Open Neovim
   nvim
   
   # Run plugin installation
   :PlugInstall
   ```

5. **For VSCode/AntiGravity users**: Install the VSCode Neovim extension:
   - Open VSCode
   - Go to Extensions (Ctrl+Shift+X / Cmd+Shift+X)
   - Search for "Neovim" by asvetliakov
   - Click Install

## Usage

### Go to File (`gf`)

Place your cursor on any import path and press `gf`:

```javascript
import Button from '@/components/Button'  // gf → opens Button.tsx
import './styles.css'                     // gf → opens styles.css
const utils = require('../utils/helpers') // gf → opens helpers.js
await import('@/lib/analytics')           // gf → opens analytics.ts
```

### Go to Definition (`gd`)

Place your cursor on a variable/function and press `gd`:

```javascript
function example() {
  const count = 0;
  
  if (true) {
    const count = 5;  // ← gd jumps here (local scope)
    console.log(count); // cursor here, press gd
  }
}
```

Use `gD` for global definition (first occurrence in file).

### Custom Commands

```vim
:ReloadPathAliases  " Reload path aliases from tsconfig.json
:CheckGdStatus      " Check current navigation configuration
```

## Configuration

The configuration automatically reads path aliases from:
- `tsconfig.json`
- `jsconfig.json`

Example:
```json
{
  "compilerOptions": {
    "paths": {
      "@/*": ["src/*"],
      "~/*": ["app/*"],
      "#components/*": ["src/components/*"]
    }
  }
}
```

