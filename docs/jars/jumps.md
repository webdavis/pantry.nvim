# jumps

The jumps jar adds keys that move to the next or previous thing: a block, a node, a function, a
class, a diagnostic, a merge-conflict marker, a paragraph, or a file in the same folder.

## Turn it on

Add `jumps` to your setup:

```lua
require("pantry").setup({ jumps = {} })
```

## What it needs

The jumps jar needs one plugin, and one more plugin adds keys. Without a plugin, the keys that need
it stay put.

| Plugin                                                                                        | What it gives you                                                       |
| --------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------- |
| [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter)                         | Installs the parser for each language. Needed.                          |
| [nvim-treesitter-textobjects](https://github.com/nvim-treesitter/nvim-treesitter-textobjects) | `]r` and `[r` returns for more languages. The text object keys need it. |

With lazy.nvim, list both as dependencies:

```lua
{
  "webdavis/pantry.nvim",
  dependencies = {
    "nvim-treesitter/nvim-treesitter",
    "nvim-treesitter/nvim-treesitter-textobjects",
  },
  opts = { jumps = {} },
}
```

## Keys

Every key takes a count. A jump from normal mode goes into the jump list, so `<C-o>` goes back.

| Keys          | Modes                            | Goes to                                                |
| ------------- | -------------------------------- | ------------------------------------------------------ |
| `{` and `}`   | Normal                           | One block level out or in                              |
| `]j` and `[j` | Normal, visual, operator-pending | The next or previous node at the same level            |
| `]r` and `[r` | Normal, visual, operator-pending | The next or previous return                            |
| `[[` and `]]` | Normal                           | The first or last line of the block around the cursor  |
| `]c` and `[c` | Normal, visual, operator-pending | The next or previous class start, or diff change       |
| `]C` and `[C` | Normal, visual, operator-pending | The next or previous class end                         |
| `]m` and `[m` | Normal, visual, operator-pending | The next or previous function start                    |
| `]M` and `[M` | Normal, visual, operator-pending | The next or previous function end                      |
| `]l` and `[l` | Normal, visual, operator-pending | The next or previous loop start                        |
| `]L` and `[L` | Normal, visual, operator-pending | The next or previous loop end                          |
| `]s` and `[s` | Normal, visual, operator-pending | The next or previous local scope                       |
| `]z` and `[z` | Normal, visual, operator-pending | The next or previous fold                              |
| `]k` and `[k` | Normal, visual, operator-pending | The next or previous conditional                       |
| `]v` and `[v` | Normal, visual, operator-pending | The next or previous assignment                        |
| `],` and `[,` | Normal, visual, operator-pending | The next or previous argument                          |
| `]3` and `[3` | Normal, visual, operator-pending | The next or previous comment                           |
| `]n` and `[n` | Normal                           | The next or previous merge-conflict marker             |
| `]E` and `[E` | Normal                           | The next or previous diagnostic error                  |
| `]W` and `[W` | Normal                           | The next or previous diagnostic warning                |
| `]P` and `[P` | Normal, visual, operator-pending | The next or previous paragraph                         |
| `]f` and `[f` | Normal                           | The next or previous file in the current file's folder |

## Neovim keys it replaces

These keys replace Neovim's own meaning:

- `]f` and `[f` no longer edit the file name under the cursor.
- `]P` and `[P` no longer put text with the indent adjusted.
- `]c` and `[c` go to the next or previous change only in a diff window.
- `]s` and `[s` no longer go to a misspelled word.
- `]z` and `[z` no longer go to the end or start of the open fold.
- `]l`, `[l`, `]L`, and `[L` no longer move through the location list.
- `]m`, `[m`, `]M`, `[M`, and `[[` no longer use Neovim's method and section motions.

Set a key to `false` in `keys` to keep Neovim's meaning.

A buffer-local mapping still wins over jumps. Some filetype plugins, such as Python's, map `]m`,
`[m`, `]M`, `[M`, and `[[` in each buffer. To stop them, set this before they load:

```lua
vim.g.no_plugin_maps = true
```

## Move between block levels

`{` and `}` move out of and back into the blocks around the cursor:

- `{` goes to the first line of the block around the cursor, and `2{` goes out two levels.
- `}` goes back down the levels that `{` came out of.
- If you move the cursor another way or edit the buffer first, `}` goes to the first block inside
  the block under the cursor.
- In visual and operator-pending mode, `{` and `}` keep their paragraph motion.

pantry has its own list of blocks for Bash, C, C#, C++, Clojure, CMake, CSS, Dart, Diff, DTD,
Elixir, fish, Git config, Go, GraphQL, Haskell, HCL, HEEx, HTML, HTTP, INI, Java, JavaScript,
JSON, just, Kotlin, LaTeX, Lua, Make, Markdown, Ninja, Nix, Nushell, Perl, PHP, PowerShell,
Protocol Buffers, Python, R, RON, Ruby, Rust, Scala, SCSS, SQL, Svelte, Swift, Terraform, TOML,
Tree-sitter query, TSX, TypeScript, Typst, Vim script, Vue, XML, YAML, Zig and Zsh.
For another language it uses the folding rules. Without folding rules, every node that spans lines
is a block.
File and hunk blocks need a `diff` command line in the patch, as in Git patches. A plain
`diff -u` patch has no file or hunk blocks.

## Move between nodes at the same level

`]j` and `[j` skip over anything nested and stop at the ends of the block. In JSON, YAML, and TOML
they move between keys at one level and between the items of a list.

## Move between returns

`]r` and `[r` stop on the `@return.outer` captures from nvim-treesitter-textobjects. pantry adds its
own captures for three languages:

- Rust: the last expression of a function body when it has no semicolon.
- Swift: a `return`, and the single-expression body of a function that declares a return type. The
  single-expression body of a closure does not count.
- Bash: a `return`, and an `echo` or `printf` that is the last command of a function, unless it
  writes to stderr with `>&2`.

## Move between text objects

The text object keys jump to the next or previous edge of the captures below.
Without nvim-treesitter-textobjects, they stay put.

| Keys          | Edge   | Captures                                   | Query group |
| ------------- | ------ | ------------------------------------------ | ----------- |
| `]c` and `[c` | Start  | `@class.outer`, `@class.inner`             | textobjects |
| `]C` and `[C` | End    | `@class.outer`, `@class.inner`             | textobjects |
| `]m` and `[m` | Start  | `@function.outer`, `@function.inner`       | textobjects |
| `]M` and `[M` | End    | `@function.outer`, `@function.inner`       | textobjects |
| `]l` and `[l` | Start  | `@loop.outer`, `@loop.inner`               | textobjects |
| `]L` and `[L` | End    | `@loop.outer`, `@loop.inner`               | textobjects |
| `]s` and `[s` | Either | `@local.scope`                             | locals      |
| `]z` and `[z` | Either | `@fold`                                    | folds       |
| `]k` and `[k` | Either | `@conditional.outer`, `@conditional.inner` | textobjects |
| `]v` and `[v` | Start  | `@assignment.outer`                        | textobjects |
| `],` and `[,` | Start  | `@parameter.inner`                         | textobjects |
| `]3` and `[3` | Start  | `@comment.outer`                           | textobjects |

In a diff window, `]c` and `[c` run Neovim's own `]c` and `[c` and go to the next or previous
change. In operator-pending mode, the move includes the character it lands on.

## Jump to Swift assignments

pantry makes Swift `let` and `var` declarations into `@assignment` text objects, so `]v` and other
keys that use `@assignment` work on them:

- The name is `@assignment.lhs`.
- The value is `@assignment.rhs`.

## Move to the ends of the block

`[[` goes to the first line of the block around the cursor, and `2[[` goes to the block around
that one. `]]` goes to the last line of the block, and `2]]` to the last line of the outer one.
Outside every block the keys stay put.

## Move between diagnostics

`]E` and `[E` stop only on errors. `]W` and `[W` stop only on warnings.

## Move between paragraphs

`]P` and `[P` run Neovim's `}` and `{` paragraph motions in every mode. They exist because `{` and
`}` are block level jumps in normal mode.

## Move between files in a folder

`]f` and `[f` open the next or previous file in the folder of the current file. In an unnamed buffer
they use the current directory.

- Names sort with digits compared as numbers, so `test2` comes before `test10`.
- Images, PDFs, archives, audio, video, fonts, lock files, swap files, `.DS_Store`,
  `lazy-lock.json`, `package-lock.json`, and `pnpm-lock.yaml` are skipped.
- Files that git ignores are skipped. Outside a git repository, or when git cannot start, no file is
  skipped for this. While `]f` or `[f` is mapped, `:checkhealth pantry` says whether git is
  installed, and warns when it is not.
- Folders are skipped. Links to files are kept.
- A buffer whose file is not in the list, such as a new file, sits between the names that sort
  around it.
- A jump past either end stops at the first or last file.

Each jump shows the position and the name, such as `4/12 init.lua`. A jump that cannot go further
adds `(first file)` or `(last file)`.

## Which keys need a parser

These keys need a tree-sitter parser for the buffer's language: `{`, `}`, `]j`, `[j`, `]r`, `[r`,
`[[`, and the text object keys. The other keys work in any buffer.

- In a buffer with no parser, `{` and `}` keep their paragraph motion, and the other keys that need
  a parser stay put.
- `{`, `}`, `[[` and `]]` use the rules in [Move between block levels](#move-between-block-levels).
  In Markdown, a block is a heading's section.

PowerShell buffers with filetype `ps1` need the `powershell` parser registered for that filetype.
If your parser setup does not register it, use `vim.treesitter.language.register("powershell", "ps1")`.

## Keys that moved to the markdown jar

The code block keys `` ]` `` and `` [` `` and the checkbox keys `]x` and `[x` now live in the
[markdown](markdown.md) jar. To turn one off, set it in `markdown` in place of `jumps`.

Before:

```lua
require("pantry").setup({ jumps = { keys = { ["]x"] = false } } })
```

Now:

```lua
require("pantry").setup({ markdown = { keys = { ["]x"] = false } } })
```

## Options

The jumps jar has one option.

| Option | Default | Meaning          |
| ------ | ------- | ---------------- |
| `keys` | `{}`    | Keys to turn off |

A key set to `false` keeps Neovim's own meaning. The other key of the pair stays on. This turns off
`]r`:

```lua
require("pantry").setup({
  jumps = {
    keys = { ["]r"] = false },
  },
})
```

## Functions

| Function       | What it does                                                     |
| -------------- | ---------------------------------------------------------------- |
| `disable()`    | Removes the keys that setup mapped. A key you mapped over stays. |
| `is_enabled()` | Says whether the keys from setup are mapped.                     |
