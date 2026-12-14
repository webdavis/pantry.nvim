# yamlect

The yamlect jar names the type of a `.yml` or `.yaml` file. A playbook gets the `yaml.ansible`
filetype so the Ansible language server can attach. A GitHub Actions workflow keeps the `yaml`
filetype, but tools can tell it apart from other YAML by its type, `github.workflow`.

## Turn it on

Add `yamlect` to your setup. It needs Neovim 0.12 or newer.

```lua
require("pantry").setup({ yamlect = {} })
```

Buffers open before the first `setup()` are not named automatically. Reopen them or give them
a type with `:Yamlect set`.

Use yamlect in place of nvim-ansible's file detection if you want yamlect to decide which files
are Ansible.

## What names a file

The first match wins: a session override, a `# yamlect:` comment, trusted project rules, your
rules, the built-in path rules, then the built-in content rules. An unmatched file is `yaml`.
The content rules read the first 200 lines rather than parsing YAML, so they can miss unusual
layouts.

The project root is the nearest folder with `.git`, `ansible.cfg` or `.ansible-lint`. A file without
a root gets the file-name and content rules, and can still take a comment or a session override.

Put the comment before the file's contents, among the leading blank lines, comments or `---`.
yamlect checks this block up to line 10,000:

```yaml
# yamlect: ansible.playbook
- hosts: all
```

An unknown name is ignored and shown by `:Yamlect explain`. Use `# yamlect: yaml` to keep a file
plain YAML even if a later rule would name it.

| Type | Filetype |
| ---- | -------- |
| `ansible.playbook`, `ansible.tasks`, `ansible.handlers`, `ansible.vars`, `ansible.meta`, `ansible.requirements`, `ansible.galaxy`, `ansible.inventory`, `ansible.rulebook` | `yaml.ansible` |
| `github.workflow`, `github.action`, `github.dependabot` | `yaml` |
| `docker-compose` | `yaml.docker-compose` |
| `gitlab` | `yaml.gitlab` |
| `helm.template` | `helm` |
| `helm.values` | `yaml.helm-values` |
| `helm.chart`, `kubernetes`, `openapi`, `cloudformation`, `yaml` | `yaml` |

yamlect publishes the dotted name as `vim.b.yamlect_type` before `FileType`. The variable is unset
on buffers yamlect did not name. Writing to it does not change the decision.

On save, yamlect checks named buffers again. If only the dotted type changes, it leaves the
filetype alone. A filetype set by hand or by a modeline takes over and clears `vim.b.yamlect_type`.

## Add types and rules

`types` maps a dotted name to a table with optional `filetype` and [schema](#yaml-schemas) fields.
A new type's filetype defaults to `yaml`. You can change a built-in type's filetype the same way.
The type `yaml` is reserved.

`rules` is a function that receives the catalog of types and returns a list. A rule has a `type`
and may have a `glob`. A glob uses `vim.glob` syntax, is case-sensitive, and matches the whole
root-relative path. `*.yml` matches at the root, while `**/*.yml` also matches subdirectories.
Omitting `glob` lets the rule match any file in a project.

```lua
require("pantry").setup({
  yamlect = {
    types = { ["acme.bundle"] = {} },
    rules = function(is)
      return {
        { glob = "exports/**/*.{yml,yaml}", type = is.acme.bundle },
        { glob = "docs/tasks/*.yml", type = is.yaml },
      }
    end,
  },
})
```

The `type` can also be a function that receives `{ path, root, lines }`. Its `path` is relative to
the root, and `lines` holds up to 200 buffer lines. Return a catalog value to name the file or
`nil` to try the next rule. A rule that fails is skipped and reported by `:Yamlect explain`.

## Share project rules

Put `.yamlect.lua` at the project root or in a folder below it. yamlect looks up from the YAML
file's folder and stops at the nearest project root. It uses the first `.yamlect.lua` it finds.
Its folder is the root for project and setup rule globs.

```lua
-- .yamlect.lua
---@type pantry.yamlect.Types
local is = ...
return {
  { glob = "ops/*.yml", type = is.ansible.playbook },
  { glob = "docs/tasks/*.yml", type = is.yaml },
}
```

The file returns the same kind of list as `rules`. If a rule is invalid, yamlect keeps the good
rules and reports the bad one. `:Yamlect explain` shows the project rules path, its trust state,
and any problems. `:checkhealth pantry` also reports the state and skipped rules.

The `---@type` line is optional. It gives completion for type names, and the Lua language server
warns about a typo such as `is.ansible.playbok`. The server needs pantry's `lua` folder in its
`workspace.library`. With lazydev.nvim, add the library entry
`{ path = "pantry.nvim", words = { "pantry%.yamlect" } }`.

Project rules run as Lua in your Neovim session. Review them before trusting them. When Neovim is
idle in Normal mode on a real YAML file, yamlect asks once per session and root, unless you are
recording a macro or no UI is attached. **Ignore** is the default and stores nothing. **View**
opens the file for review. **Deny** keeps that rules file from running or prompting again.

After reviewing the file, run `:Yamlect trust`. yamlect keeps its own trust list in Neovim's
state folder. It records the real path and a fingerprint of the text you approved. If the rules
file is open, the command approves the buffer text. Only matching bytes on disk can run, unless
the file is in a trusted folder. Saving changed text does not approve it. If yamlect cannot read
the trust list, it does not run project rules. Files over 1 MiB do not run. The step limit guards
against accidental loops. It is not a sandbox, a timeout or a memory limit.

To allow project rules under a folder, set `trusted_folders = { "~/workspaces/mine" }`.
The default is empty. Missing folders are skipped. `:checkhealth pantry` lists them as information,
not as warnings. After resolving symlinks, only a file named `.yamlect.lua` under a trusted folder
is approved by that setting. Only list folders you trust: **any `.yamlect.lua` that arrives there
can run without asking**, including changes from a pull or a newly cloned repository. A deny still
wins.

## YAML schemas

When a client named `yamlls` attaches to a buffer yamlect named, yamlect can supply a schema for
that file. Only these types have built-in schemas, which yaml-language-server fetches over the
network:

| Type | Schema |
| ---- | ------ |
| `kubernetes` | The server's `kubernetes` keyword |
| `openapi` | Swagger 2.0 for a top-level `swagger: 2…`, OpenAPI 3.x otherwise |
| `cloudformation` | AWS's SAM schema, which covers both plain CloudFormation and SAM templates |

For `github.workflow`, `github.action`, `github.dependabot`, `docker-compose`, `gitlab` and
`helm.chart`, yamlect leaves filename matches to the server's own catalog.

A matching `yaml.schemas` setting, a yaml-language-server modeline or an inline `$schema` takes
precedence. yamlect does not edit your settings or the buffer. Each `json/schemaAssociations`
notification replaces all associations the client previously sent through that method, including
associations sent by other plugins on the same client.

Set `schema` in `types` to add a schema to a custom type or replace one on a built-in type. Set
`schema = false` to remove a built-in default without changing the type or filetype:

```lua
require("pantry").setup({
  yamlect = {
    types = {
      ["acme.bundle"] = { schema = "https://example.com/bundle.schema.json" },
      kubernetes = { schema = false },
    },
  },
})
```

`:Yamlect explain` shows the association yamlect sent, even if a higher-priority schema wins.

## Commands and functions

| Command | Lua mirror | What it does |
| ------- | ---------- | ------------ |
| `:Yamlect explain` | `explain(buf)` | Shows the applied type, filetype, root, winning rule, project rules trust state and any problems. Returns the decision or `nil`. It does not run the rules again. |
| `:Yamlect set [type]` | `set(buf, name)` | Picks a dotted type name for this buffer. Leave the name out to choose from the list. The override is kept in memory, never written to the file. |
| `:Yamlect reset` | `reset(buf)` | Removes the override and goes back to the rules. |
| `:Yamlect trust` | `trust(buf)` | Approves the project rules text and checks the open YAML buffers under that root again. |
| `:Yamlect deny` | `deny(buf)` | Blocks the project rules file by path and checks the open YAML buffers under that root again. |

Call the Lua functions from `require("pantry.yamlect")`. Omit `buf` or use `0` for the current
buffer. `disable()` turns the jar off, gives Neovim back its earlier YAML detection, and clears
its buffer variables and schema associations. `is_enabled()` says whether the jar is on.

Calling `setup()` again replaces the options and checks already named buffers with the new
rules. Overrides stay in effect if their type is still registered.

## Run a linter only for one type

In your nvim-lint call, filter `actionlint` by the current buffer's type so it does not run on
other files that share the `yaml` filetype:

```lua
require("lint").try_lint(nil, {
  filter = function(linter)
    return linter.name ~= "actionlint" or vim.b.yamlect_type == "github.workflow"
  end,
})
```
