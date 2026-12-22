# ansible

The ansible jar runs playbooks and roles in a real terminal and shows how the run goes. You stay in
your file while it runs. A run view shows the live output, the task and the hosts. A statusline
segment shows the run when the view is hidden.

## Turn it on

Add `ansible` to your setup. Turn on [yamlect](yamlect.md) too, because the jar acts only in files
that yamlect names Ansible.

```lua
require("pantry").setup({ yamlect = {}, ansible = {} })
```

The jar maps `K` in Ansible files, as [Results](#results) shows. It maps no other key. Give each
action a key, as [Keys](#keys) shows. Every action also works as
`:Ansible <action>`.

## What it needs

- `ansible-playbook`. The jar looks for it in each project in this order: `uv run ansible-playbook`
  when the project has `uv.lock`, then `.venv/bin/ansible-playbook`, then your `PATH`.
- The yamlect jar. Without it, no file is named Ansible. `:Ansible run` then says so and runs
  nothing. `:checkhealth pantry` says which Ansible the project in the working directory runs, and
  what is missing. For a `uv.lock` or `.venv` project it also checks that the Ansible in `.venv`
  runs, and says to run `uv sync` when it does not.

A project is the nearest folder with `ansible.cfg`. Without one, it is the folder of the file. Each
run starts in the project folder.

## Actions

| Action     | What it does                                                              |
| ---------- | ------------------------------------------------------------------------- |
| `run`      | Run the playbook. In a file of a role, ask for hosts and run that role.    |
| `dry-run`  | The same, with `--check --diff`                                           |
| `run-last` | Repeat the last run of the project, with the same mode and hosts          |
| `view`     | Show or hide the run view                                                 |
| `runs`     | Show the run view with the cursor in its list of runs                     |
| `stop`     | Stop the current run, after a `[y/N]` question                            |
| `options`  | Open the options screen of the playbook or role                           |
| `task`     | Run only the task under the cursor, or the selected tasks, on hosts you pick |
| `failures` | Open the quickfix list of the failed tasks of the current run             |
| `uses`     | List the uses of the role, handler, variable or template here             |
| `outline`  | Show the tasks the playbook runs, across its static imports               |
| `hosts`    | Pick a host of the inventory and open an ssh terminal to it               |
| `evaluate` | Ask for a host and show the value of the Jinja here, or of the selection  |
| `preview`  | Ask for a host and render this template, as saved, beside it              |
| `trust`    | After a question, let the jar run this project's programs until Neovim quits |

Before a run, the jar saves the changed files of the project. When a file cannot be saved, the run
does not start, and a notice names the file.

A role run asks for a host pattern, such as `admin` or `bob:mouse`. It never runs on localhost by
itself. An empty answer runs nothing. The jar writes a small playbook, `.pantry-role-<number>.yml`,
beside the role's `roles` folder, so the `group_vars` beside your playbooks load. It removes the
file when the run ends.

## Keys

The keys are buffer-local. They map in files that yamlect names Ansible, and in Jinja templates
inside an Ansible project. These keys are suggestions:

```lua
require("pantry").setup({
  yamlect = {},
  ansible = {
    keys = {
      ["<leader>ar"] = "run",
      ["<leader>ad"] = "dry-run",
      ["<leader>al"] = "run-last",
      ["<leader>av"] = "view",
      ["<leader>ah"] = "runs",
      ["<leader>ax"] = "stop",
      ["<leader>ao"] = "options",
      ["<leader>at"] = "task",
      ["<leader>au"] = "uses",
      ["<leader>ai"] = "outline",
      ["<leader>as"] = "hosts",
      ["<leader>ae"] = "evaluate",
      ["<leader>ap"] = "preview",
    },
  },
})
```

## Read the project

`gf` on a line that names a file, a role, a handler or a variable goes there. It follows the order in
which Ansible searches. When there are several targets, they go to a new quickfix list. `K` shows the
path and the first lines of such a target, and a role's task files, defaults and description. On a
module or a keyword, `K` shows its `ansible-doc` docs. On a variable, it shows every definition, the
one that wins first, and the last value `evaluate` gave for it. On `hosts:`, it shows the hosts of a
static inventory that match.
A decrypted vault answers `gf` and `K` first, then a task line with results opens its card, then
the project answers. Where none of them has anything to say, `gf` and `K` do what they did before:
your mapping, the language server's hover, or Neovim's own key.

The project never reads a decrypted vault. It reads vault files from disk, where they are
encrypted, so a `vault_` variable used with an encrypted vault in the project gets no warning. A
decrypted vault gets no warnings or completion, and `uses`, `outline`, `evaluate` and `preview`
refuse to run in it.

A project outside `trusted_folders` runs none of its programs unasked: no `ansible-vault` or vault
password script, no inventory script or plugin, and nothing from its `.venv`, `uv` or `ansible.cfg`.
Only `run`, `dry-run`, `run-last` and `task` start its playbook, as you ask them to. Before the first
other action that would run one, such as opening a vault, a `vault` action, `evaluate`, `preview`,
`hosts` or a host picker, the jar asks once whether to run the project's programs. A yes lasts until
Neovim quits, and so does the trust of a trusted folder the jar has used. A no leaves a vault as it is
on disk, and vaults opened after it ask nothing more; every action you ask for, such as
`:Ansible trust` or a `:write`, asks again. After a yes, `:edit` decrypts the vault. With no screen to
ask on, as with `--headless`, or in a macro or `:normal`, the answer is no. `gf`, `K`, the warnings, completion and `:checkhealth pantry`
never ask. `:Ansible trust` asks for the current project. In a trusted folder nothing asks.

The jar asks Ansible without a vault password. Ansible gets a dummy password and skips the encrypted
files in `group_vars` and `host_vars`, so nothing is decrypted. A value comes from a small playbook,
`.pantry-eval-<pid>-<n>.yml`, in the project, in check mode. The jar removes the file. When Neovim
is killed during a query, the next setup removes it.

### Warnings

The jar shows warnings as diagnostics. It reads them from the files and does not run Ansible:

- a `notify` that names no handler
- a role, a file or a template that is not where Ansible looks
- a variable that is defined nowhere in the project
- a handler that no task notifies

A name built from a variable gets no warning. Facts, `register`, `set_fact`, loop variables,
`vars_prompt` and the inventory count as definitions. A variable that has a `default`, an
`is defined` check or `mandatory` anywhere may come from extra vars, so it gets no warning. With a
dynamic inventory there is no variable warning.

### Completion

The jar sets `omnifunc` in its buffers. Press `Ctrl-x Ctrl-o` to complete handler names after
`notify:`, roles, tags, hosts and groups after `hosts:`, and variables in `{{ }}` and after `when:`.
Another completion plugin can call `require("pantry.ansible").completions()`. It returns the start
column and the items under the cursor, or nil.

These features need the yaml tree-sitter parser. `:checkhealth pantry` says when it is missing.

## The run view

The run view is one bordered float over most of the editor. It takes your `'winborder'`, or rounded
when you have none. Its title names the run and its footer lists the keys of the focused pane. The
live terminal takes the left side. Above it, two lines give how the run goes and its time, then the
task as `12/40` with the counts of that task's hosts. When the run ends, the counts cover the whole
run. On failure the header names an affected host and the task that failed, when known. `+3` after
a name means three more hosts.

The sidebar on the right lists runs newest first. `›` marks the run in view. Each run takes two
lines: its number and playbook, then where it is and its time.

| Key                  | Where       | What it does                                  |
| -------------------- | ----------- | --------------------------------------------- |
| `i`                  | output      | Type into the run, such as a password         |
| `Ctrl-\` `Ctrl-n`    | output      | Stop typing                                   |
| `j`, `k`, mouse      | list        | Pick a run and show its output                |
| `Tab`                | both        | Go between the list and the output            |
| `?`                  | both        | Show more keys or return to the run summary   |
| `l`, `Enter`         | list        | Go to the output                              |
| `r`                  | both        | Run the picked run again, as a new run        |
| `x`                  | both        | Stop the picked run, after a question         |
| `q`                  | both        | Hide the view                                 |

A run's terminal starts as wide as the output pane, so Ansible's banners fit it. Ansible reads its
width once, when the run starts.
Ansible draws its banners at least 79 columns wide, so they wrap in an output pane under 80 columns.

When the view is narrower than 70 columns inside, the list folds away and `Tab` or `l` swaps the list
and the output. Your view key also hides the view from inside it. Hiding the view never stops a run. The
view opens by itself only when a run that you just started asks for a password before its first
play, and you typed nothing since the launch. Otherwise you get a notice. `r` on a run that is still
going starts nothing.

The jar keeps the output of running runs and of the last 20 finished runs, for the session. The list
of runs comes back after a restart, without the output. It is in `ansible-runs.json` under
`stdpath("state")/pantry`. It holds the playbook, the mode, the hosts, the start, the time and the
result, and nothing else. Two Neovims add their runs to the same file. A run that is still going
when you quit Neovim is stopped. A second `setup()` keeps the runs that are going.

## Results

When a run ends, each task's name line shows how it went, right-aligned after the source text and
after any other text at the end of the line, such as a linter's. For example:
`failed 1 · changed 1 · ok 1  72s`. The time is that of the slowest host. A narrow window shows
short marks instead: `!` failed, `x` unreachable, `?` failed but ignored, `+` changed, `=` ok and
`-` skipped, such as `!1 +1 =1 72s`. When even the marks do not fit after the source, that line
shows nothing. The jar never moves or covers your text. A dry run says `would change`.

These badges belong to one run: the last one you started, or the one you picked in the list of
runs. A new run clears them. They show while a file's text is the text that ran, so a change hides
them and undoing it brings them back. A file saved after the run started gets no badges.

`K` on a task with badges opens a card. It lists each host with its result, its time and the first
line of its message. `j` and `k` pick a host, `Enter` shows its whole message and the error output,
`d` opens its change as a diff, and `q` closes the card. A narrow card shows at most three lines of
the message. On any other line, `K` describes what the line names, as
[Read the project](#read-the-project) says.

The diff opens in a new tab: the file before on the left and after on the right, stacked in an
editor narrower than 60 columns. Move between changes with `]c` and `[c`. `q` closes the tab and
goes back to the card. When
the host reported no diff, a notice says so.

When a run has failed tasks, the jar puts them in a new quickfix list, named after the run. Your
current quickfix list stays the current one, and no window opens. `:Ansible failures` makes the
run's list current and opens it. `q` closes that window.

## Options

`:Ansible options` opens a small screen for the playbook or role:

| Key | Choice     | What it gives `ansible-playbook`                                   |
| --- | ---------- | ------------------------------------------------------------------ |
| `h` | Hosts      | `--limit` with the hosts you mark. For a role, its hosts           |
| `t` | Tags       | `--tags`. Type the tags, separated by commas                       |
| `e` | Extra vars | `-e @file` or `-e name=value`. Separate them with spaces           |
| `v` | Verbosity  | `-v` to `-vvvv`. Each press adds one, then goes back to normal     |
| `d` | Dry run    | `--check --diff`                                                   |

`R` saves the choices and runs. `q` closes the screen and keeps nothing. A missing extra vars file,
or a role with no hosts, keeps you on the screen. The host list comes from
`ansible-inventory --graph`, run the way the project runs `ansible-playbook`. `Space` marks a
host, `/` filters by host or group, and `Enter` uses the marked hosts.

The jar keeps the choices of each playbook in `ansible-options.json` under `stdpath("state")/pantry`.
`run` and `dry-run` use them. `run` always runs for real and `dry-run` always runs with
`--check --diff`. A remembered dry run applies only to `R` on the options screen. For an extra var
with a value, the jar keeps only its name, in the file and in memory. Each run that needs the value
opens the options screen, which asks for it at `R` without showing it. `e` shows such a var as
`name=`. Typed values do not go into the input history. `run-last`
repeats a run with the same choices. It does not repeat a run with a typed value, nor after a
restart a run that had choices, because they are gone.

## Run only some tasks

`:Ansible task` runs the task under the cursor. From a visual selection, `<leader>at` runs every
task that the selection touches. First you mark the hosts. In a playbook, the jar writes a small
playbook, `.pantry-task-<number>.yml`, beside the file. It holds the play's header and handlers and
the chosen tasks, without the play's roles. In a role's tasks file, the jar writes the chosen tasks
to `.pantry-task-<number>.yml` in that folder, and a playbook that imports them with the role beside
the role's `roles` folder, so the role's defaults, files and handlers apply. That playbook gathers no
facts. The jar removes the files when the run ends, and removes those of a Neovim that crashed at
the next task run. The badges show on your file. `run-last` repeats a task run only while its file
is unchanged.

The jar refuses, and says why, when it cannot run exactly those tasks: a task inside a `block`
(select the whole block), tasks in two plays, a handler, a tasks file outside a role, or a role whose
`meta/main.yml` lists dependencies, since those roles would run too.

## Vault

The jar opens an encrypted vault of an Ansible project decrypted, and saves it encrypted under its
vault ID. It needs `ansible-vault`, found the same way as `ansible-playbook`. When `ansible.cfg` or
the environment names a password file or an identity list, `ansible-vault` reads the password from
it. Otherwise the jar asks for the password once, with a hidden prompt, and keeps it in memory until
`disable()` or until Neovim exits. It drops the spaces around a typed password, as Ansible does, and
refuses a password with a line break. A wrong password leaves the buffer encrypted and says so. `disable()` and
`setup({ enabled = false })` put the encrypted text back in each open vault, drop its unsaved
changes and say which vaults had some.

| Action                | What it does                                                                |
| --------------------- | --------------------------------------------------------------------------- |
| `vault encrypt`       | Encrypt the current plain file with the project's vault ID, or one you pick |
| `vault decrypt`       | Write the current vault as plain text, after a question that says so        |
| `vault rekey`         | Encrypt the current vault with a new password that you type twice, hidden   |
| `vault edit`          | Edit the inline `!vault` value under the cursor in a float                  |
| `vault encrypt-value` | Encrypt the plain value under the cursor as an inline `!vault` value        |
| `vault diff`          | Show what changed in this vault since the last commit, decrypted            |

When the project has several vault IDs, `vault encrypt` asks which one. Two different passwords for
`vault rekey` change nothing. `:Ansible vault d<Tab>` completes the second word.

Each write goes to a temporary file beside the vault, which is then renamed over it. When a step
fails, the file stays as it was, and a notice says why; `:messages` keeps the whole reason. A vault
with other hard links is not saved, because those names would keep the old text. A vault whose
vault ID the project does not name saves under that ID with the project's password file. Without a
password file, such a vault opens read-only, and a notice says why. After a rekey with a password
file, put the new password in that file.

| Key  | Where                    | What it does                                                |
| ---- | ------------------------ | ----------------------------------------------------------- |
| `K`  | an inline `!vault` value | Show the value in a float that closes when the cursor moves |
| `K`  | a `vault_` variable      | Name the vault and line that define it, without the value   |
| `gf` | a `vault_` variable      | Open the vault that defines it, at that line                |
| `q`  | the vault diff           | Close the diff tab                                          |

A file named like a vault, such as `vault.yml`, that is not encrypted gets a warning on its first
line.

`:checkhealth pantry` says if the project in the working directory finds `ansible-vault`, and if it
names a password source. It never runs the password source.

The jar guarantees these things for a decrypted vault:

- No write command puts plain text on disk. `:w`, `:w!`, `:saveas`, `:wall`, `:x` and a write of
  some lines all write encrypted text. An append to another file writes nothing. The panes of the
  vault diff and the `K` float of a `!vault` value write nothing at all.
- A save never writes over a vault that changed on disk since it was read, until `:w!`.
  `vault rekey` and `vault decrypt` never write over it.
- No swap file, undo file or backup. `vault encrypt-value` leaves the plain value in no undo step.
- No file mark in ShaDa, and no copy in a session or a view.
- No language server that `vim.lsp.enable` starts, also when it is enabled after the vault opens.
- `K` and `gf` echo none of its text. Visual `K` and `gx` hand no text to another program.
- The autosave and autoreload jars leave it alone.

The jar cannot protect these things:

- Text that you yank, delete or change goes to registers, and registers can go to ShaDa.
- Searches and substitutions go to their history, which goes to ShaDa.
- Text that you give to a shell command, such as `:w !cmd`, `:%!`, `gq` with `'formatprg'` or `=`
  with `'equalprg'`.
- The clipboard.
- A word that you add to a spell file with `zg`.
- A language server that you start by hand.
- The scrollback of a terminal.
- Other plugins that read buffers.
- A typed password, which stays in memory until `disable()` or until Neovim exits.

A decrypted vault also works differently from a plain file in these ways:

- A change that another program makes to the file is found only when you save.
- A second Neovim opens the vault with no swap file warning.
- An autocommand that writes without `nested`, such as `autocmd FocusLost * wall`, fails with
  `E676` on a decrypted vault.

## Colours

The jar links its highlight groups to standard groups, so any colour scheme colours them. Set a group
yourself to change it; the jar's link gives way to yours.

| Group                   | Links to          | Colours                                         |
| ----------------------- | ----------------- | ----------------------------------------------- |
| `PantryAnsibleOk`       | `DiagnosticOk`    | `ok`, `done` and their counts                   |
| `PantryAnsibleChanged`  | `DiagnosticWarn`  | `changed`, `would change`, `stopped`, questions |
| `PantryAnsibleFailed`   | `DiagnosticError` | `failed`, `unreachable`                         |
| `PantryAnsibleSkipped`  | `Comment`         | `skipped`, ignored failures, lost runs          |
| `PantryAnsibleRunning`  | `DiagnosticInfo`  | runs that are going                             |
| `PantryAnsibleHeading`  | `Title`           | float titles, current task and outline plays    |
| `PantryAnsibleKey`      | `Special`         | keys in the footers                             |
| `PantryAnsibleSelected` | `Special`         | the `›` beside the selection                    |
| `PantryAnsibleDim`      | `Comment`         | times, paths and other quiet text               |

Every float of the jar has a buffer named `ansible://…` with a file type `pantry-ansible-…`, such as
`ansible://run/3` and `pantry-ansible-output` for a run's terminal, so a statusline can name it.

## Notices

The jar sends one notice when a run ends, such as `ansible #7 site.yml failed  2 ok  1 failed
04:38`. It sends one notice when a hidden run waits for a password. That notice names the key that
shows the run.

## Statusline

`require("pantry.ansible").status(width)` returns one string for your statusline, such as
`ansible #7 site.yml  12/40 Install fail2ban`. Give a width under 40 for the short form, such as
`#7 12/40 Install fail2ban`. With two runs going, it adds `+1`. During a dry run, the segment says
`dry run`. It is empty while the run view is open and five seconds after the last run ends.

```lua
vim.o.statusline = "%f %= %{v:lua.require'pantry.ansible'.status()}"
```

The jar redraws the statusline when a run changes.

## The callback

The jar ships a small Ansible callback plugin. It sends each play, task and host result to the jar,
while the normal output still shows in the terminal. The jar adds the plugin through
`ANSIBLE_CALLBACK_PLUGINS` and keeps the folders that your `ansible.cfg` or environment set. Nothing
goes to disk. A task with `no_log` sends no message and no diff. When the plugin does not load, such
as under a wrapper that clears the environment, the view says `Terminal only` and the rest works.

## Options

| Option    | Default | What it does                                                         |
| --------- | ------- | -------------------------------------------------------------------- |
| `keys`    | `{}`    | Keys to actions, as [Keys](#keys) shows                              |
| `command` | none    | A program name or a list of words that replaces `ansible-playbook`   |

```lua
require("pantry").setup({ ansible = { command = "ansible-playbook-wrapper" } })
```
