# Claude Code status line

A status line for [Claude Code](https://code.claude.com/docs/en/statusline): the machine's
name, model and effort, repo and branch, a bar of the whole context window with the
auto-compact mark in it, and the plan's weekly limits. One script, and two optional ones
beside it. It came out of [roest1/dotfiles](https://github.com/roest1/dotfiles) with its history.

![The status line under Claude Code's input box as the context fills: the bar lights cell by cell from blue toward red and the token count climbs from 20k, turns orange then red near the 400k mark, and drops back after compaction](context-bar.gif)

The context bar over one conversation, sped up: it fills, compaction empties it, and it
starts again. The line refreshes every second, so the bar eases to a new fill and a sheen
walks along it while Claude is working.

![The same terminal window with its right edge dragged in and out, then its top corner in a circle. The status line stays one line under the input box: pieces drop as the window narrows and return as it widens](demo.gif)

However the window is resized, the line stays one line. Both clips are real Claude Code in
WezTerm, with made-up usage numbers, repo and replies.

## Reading the line

- **Host:** the machine the session runs on, as the prompt's `\h` gives it.
  `STATUSLINE_HOST` in the `env` block of `~/.claude/settings.json` replaces it; empty
  hides it.
- **Model** and effort, with `no-think` and `fast` when they apply.
- **Repo** (or the folder, outside one) and its branch, plus `REBASE`, `MERGING` or
  `CHERRY-PICKING` mid-operation.
- **Context bar:** the model's whole window. `│` marks the auto-compact window. Cells past it
  are darker. The numbers are tokens used, the mark and the window.
- **Weekly limit** used, and when it resets.

Claude Code compacts a little before the window it is set to: about 367k at 400k, and about
967k after `/autocompact 1M`
([its docs](https://code.claude.com/docs/en/model-config#compaction-near-400k-on-a-1m-model),
read 2026-12-26).

The mark follows that window however it was set, by `/autocompact`, the `autoCompactWindow`
setting, `--autocompact` or `CLAUDE_CODE_AUTO_COMPACT_WINDOW`, and moves to the bar's end
with auto-compact off. The script works it out from the `used_percentage` Claude Code sends
it, which needs Claude Code 2.1.336 or later. Before a conversation's first reply there is
no percentage, and the mark is the variable when set, else 400k on a 1M window, else the
window itself.

The line never wraps to a second one. When the terminal is too narrow, pieces go, in this
order: the Fable figure, the reset times, the bar's spare cells, the limits, the host, the
repo and branch, the bar. The status row drops pieces in the prompt's order: untracked,
unstaged, staged, ahead/behind, CI, unmerged.

## Install

```sh
mkdir -p ~/.claude/statusline
curl -fsSL https://raw.githubusercontent.com/roest1/claude-statusline/main/statusline.sh \
  -o ~/.claude/statusline/statusline.sh
chmod +x ~/.claude/statusline/statusline.sh
```

Then point Claude Code at it in `~/.claude/settings.json`:

```json
"statusLine": {
  "type": "command",
  "command": "~/.claude/statusline/statusline.sh",
  "refreshInterval": 1
}
```

Or let `jq` add it, keeping the rest of the file (and the file itself, if it is a symlink):

```sh
f=~/.claude/settings.json; [ -s "$f" ] || echo '{}' >"$f"
jq '.statusLine = {type: "command", command: "~/.claude/statusline/statusline.sh", refreshInterval: 1}' \
  "$f" >"$f.new" && cat "$f.new" >"$f" && rm "$f.new"
```

It shows up at Claude Code's next status update; no restart is needed. To update, run the
`curl` again. To remove it, delete the `statusLine` entry and `~/.claude/statusline/`.

To keep up with changes instead, clone this repo and point `command` at
`statusline.sh` in the clone.

### Optional: the per-model weekly limits

Claude Code [tells a status line](https://code.claude.com/docs/en/statusline#rate-limit-usage)
the plan's all-models weekly figure, not the per-model ones (Fable has its own).
`statusline-usage.sh` gets those from the endpoint Claude Code's `/usage` command reads.

![Two status lines: statusline.sh alone ends "weekly 47%"; with statusline-usage.sh it ends "weekly (47% all, 65% fable)"](usage.png)

**Install it only if you accept what it does:**

- It reads your Claude Code login token from `~/.claude/.credentials.json` and sends it to
  `api.anthropic.com`, the host it came from. It never prints or stores it.
- The endpoint is undocumented and may change. When it fails, the line falls back to Claude
  Code's own weekly figure.
- Anthropic has not said this call is allowed. It is a script using your login, not an API
  key. For a personal plan, the [Consumer Terms](https://www.anthropic.com/legal/consumer-terms)
  (section 3) restrict access "through automated or non-human means" without an API key or
  explicit permission, and Claude Code's rules on
  [authentication and credential use](https://code.claude.com/docs/en/legal-and-compliance#authentication-and-credential-use)
  say the login is "designed to support ordinary use of Claude Code and other native
  Anthropic applications" (both read 2026-12-30).
- It asks at most every 5 minutes, in the background, so the line never waits on it. In
  WezTerm it asks only while someone is there: a window showing the session had a key or a
  click in the last 30 minutes. A tab you come back to has its figure again within about 6
  seconds. In another terminal it cannot tell, and asks whenever a session is open.

**Why I run it anyway.** None of this is Anthropic's permission. I think it stays inside what
those rules are for:

- It asks one thing: your own plan's usage, from the endpoint Claude Code's `/usage` reads.
  It runs no model.
- What the credential rules name as not permitted is offering Claude login in another
  product, routing requests through a plan's login for other users, and collecting or
  storing logins. This does none of them: your login goes from your machine to Anthropic and
  nowhere else.
- It sends curl's own name, not Claude Code's. Anthropic has said it took steps against tools
  "spoofing the Claude Code harness" (January 2026,
  [quoted by The Register](https://www.theregister.com/2026/02/20/anthropic_clarifies_ban_third_party_claude_access)).
- Claude Code starts it, as its status line, and in WezTerm it asks only while you are at the
  terminal.

It is a workaround. It goes when Claude Code hands a status line the per-model figures, or
when Anthropic says not to call this. The account at stake is yours, so read the two pages
before you install it.

```sh
curl -fsSL https://raw.githubusercontent.com/roest1/claude-statusline/main/statusline-usage.sh \
  -o ~/.claude/statusline/statusline-usage.sh
chmod +x ~/.claude/statusline/statusline-usage.sh
```

`statusline.sh` uses it only when it sits in the same folder, so deleting the file turns it
off.

### Optional: GitHub markers and the pull request

`statusline-github.sh` adds what [roest1/PS1](https://github.com/roest1/PS1) shows around the
branch: 🌎 or 🔒 for a public or private repo, 🛡️ for a branch with protection rules, and
the branch's open pull request as a link, `#217`, in the color of its review state (yellow
pending, green approved, red changes requested, grey draft). Ctrl+click opens it.

![The status line alone shows "app main"; with statusline-github.sh it shows a globe or a lock before the repo, a shield after a protected branch, and #217 in yellow, green, red or grey](github.png)

```sh
curl -fsSL https://raw.githubusercontent.com/roest1/claude-statusline/main/statusline-github.sh \
  -o ~/.claude/statusline/statusline-github.sh
chmod +x ~/.claude/statusline/statusline-github.sh
```

It asks GitHub through `gh`, logged in, at most once a minute per repo and branch, in the
background. A branch shows its markers one refresh after the answer arrives.

Then turn off Claude Code's own PR badge, which would show the same number again under the
status line:

```sh
~/.claude/statusline/statusline.sh --setup
```

It sets `"prStatusFooterEnabled": false` in `~/.claude.json`, Claude Code's global config
(**Show PR status footer** in `/config`; it is not a `settings.json` key), changing nothing
else there and nothing when it is already off. Run it again after an update: an open Claude
Code session can save an older copy of that file and turn the badge back on. To get the
badge back, delete `statusline-github.sh` and turn the setting on in `/config`. When the
badge is on, Claude Code also hands the PR to the status line, which then prefers it to its
own answer.

Each marker can be replaced or hidden, in the `env` block of `~/.claude/settings.json`:
`STATUSLINE_ICON_PUBLIC`, `_PRIVATE`, `_PROTECTED`, and `_PR` (the `#` before the number).
Empty hides it. For an icon that is not one double-width emoji, also give its width, such as
`"STATUSLINE_ICON_PROTECTED_W": "1"` for a Nerd Font glyph.

### The status row

A second row, flush right, says what the prompt's right side says. It is on by default.

![The status row in five states: only the CI result on a clean branch; staged, unstaged and untracked counts; commits to push and pull with CI running; an unmerged file mid-rebase with a failed check; and a warning that the temp folder is 84% full](status-row.png)

It counts files left conflicted, the working tree, and commits to push and to pull, and
shows this commit's GitHub Actions with the age of its newest run. It shows only what is
true, so a clean, pushed branch shows only its CI. `⚠️ tmp 84% full` appears when the
filesystem under Claude Code's temp folder is at least 80% full (`STATUSLINE_TMP_WARN`).

The counts come from one `git status`, run in the background at most every 3 seconds, so
they trail the tree by a few seconds. That `git status` never takes git's index lock. CI
needs `statusline-github.sh`. To turn the row off, and with it every `git status`, set
`"STATUSLINE_GIT_ROW": "0"` in the `env` block. Its icons are `STATUSLINE_ICON_AHEAD`,
`_BEHIND`, `_CI_PASS`, `_CI_FAIL`, `_CI_RUN` and `_TMP` (the ⚠️ before the temp folder's
warning), set the same way as the markers.

### In Antigravity CLI (agy)

The same script draws agy's status line: agy sends a status line command nearly the input
Claude Code does, and the script tells them apart by its `"product": "antigravity"`. Add it
to `~/.gemini/antigravity-cli/settings.json`, or pass it for one session with `agy
--settings`:

```json
"statusLine": {
  "type": "command",
  "command": "/home/you/.claude/statusline/statusline.sh"
}
```

What differs there (agy 1.5.29):

- The limits are agy's own, from its input: the Gemini 5-hour and weekly quota, or the
  third-party one when the model is not Gemini. `statusline-usage.sh` and the taps are
  Claude's and never run.
- The bar has no auto-compact mark, since agy does not say where it compacts: it is
  `312k/1M`, used and the window.
- No animation while idle: agy runs the command when something changes, not every second,
  and `refreshInterval` does nothing.
- No 🌍, 🛡️, pull request or CI: agy does not send the repo's GitHub owner and name, which
  `statusline-github.sh` needs. The status row's counts still show.

## Requirements

- **Claude Code or agy.** It reads the JSON either sends a status line command on stdin, so
  it does not work with other coding agents, such as Pi.
- **Linux, bash 5 and `jq`.** Tested on Fedora and RHEL. macOS is not supported: its bash is
  3.2.
- **A terminal with true color** and a font that has `▉`.
- For `statusline-usage.sh`: `curl`, and `flock` and `setsid` from util-linux (on Fedora
  and RHEL they already are).
- For `statusline-github.sh`: `gh`, logged in (`gh auth login`), a color emoji font in the
  terminal, and a terminal that opens OSC 8 links (WezTerm, Kitty, iTerm2) for the PR link.

## Taps

When the plan's usage numbers change, the script starts each executable in
`~/.config/dotfiles/statusline.d/` in the background, with the same JSON on stdin, and
discards its output. That is how another tool can collect the plan's usage without a second
status line. With the folder absent it costs nothing.

The reference for how it works is the comment at the top of each script.

## Working on it

`./test.sh` draws the line from made-up input at every width, with no login and no network. CI runs
it with `shellcheck --severity=warning *.sh`.
