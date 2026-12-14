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

The jar maps no key. Give each action a key, as [Keys](#keys) shows. Every action also works as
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
    },
  },
})
```

## The run view

The run view is one float over the editor. At the top, three lines show the run number, the
playbook, the mode, the time, the play, the task as `12/40` and the hosts of that task. The live
terminal is in the middle. The bottom line lists the keys. The list of runs is on the left, newest
first.

| Key                  | Where       | What it does                                  |
| -------------------- | ----------- | --------------------------------------------- |
| `i`                  | output      | Type into the run, such as a password         |
| `Ctrl-\` `Ctrl-n`    | output      | Stop typing                                   |
| `j`, `k`, mouse      | list        | Pick a run and show its output                |
| `Tab`                | both        | Go between the list and the output            |
| `l`, `Enter`         | list        | Go to the output                              |
| `r`                  | both        | Run the picked run again, as a new run        |
| `x`                  | both        | Stop the picked run, after a question         |
| `q`                  | both        | Hide the view                                 |

Ansible draws its banners at least 79 columns wide, so they wrap in an output pane under 80 columns.

When the editor is narrower than 60 columns, the list folds away and `l` swaps the list and the
output. Your view key also hides the view from inside it. Hiding the view never stops a run. The
view opens by itself only when a run that you just started asks for a password before its first
play, and you typed nothing since the launch. Otherwise you get a notice. `r` on a run that is still
going starts nothing.

The jar keeps the output of running runs and of the last 20 finished runs, for the session. The list
of runs comes back after a restart, without the output. It is in `ansible-runs.json` under
`stdpath("state")/pantry`. It holds the playbook, the mode, the hosts, the start, the time and the
result, and nothing else. Two Neovims add their runs to the same file. A run that is still going
when you quit Neovim is stopped. A second `setup()` keeps the runs that are going.

## Notices

The jar sends one notice when a run ends, such as `ansible #7 site.yml failed  2 ok  1 failed
04:38`. It sends one notice when a hidden run waits for a password. That notice names the key that
shows the run.

## Statusline

`require("pantry.ansible").status(width)` returns one string for your statusline, such as
`ansible #7 site.yml  12/40 Install fail2ban`. Give a width under 40 for the short form, such as
`#7 12/40 Install fail2ban`. With two runs going, it adds `+1`. It is empty five seconds after the
last run ends.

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
