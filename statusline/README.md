# Claude Code Statusline

A custom statusline for [Claude Code](https://docs.anthropic.com/en/docs/claude-code) that displays project info, usage limits, and progress bars.

## Screenshot

![statusline screenshot](./screenshot.png)

## Features

- **Project info** - directory, git branch, staged/unstaged/untracked counts
- **Model** - current model name
- **Clock** - date and time, highlights in yellow during 17:00-20:00
- **Context window** - usage percentage with progress bar
- **Current (5h) limit** - usage with countdown to reset
- **Weekly (7d) limit** - usage with countdown to reset

```
~/my-project main ~2 ?1 [Opus 4.6 (1M context)]   Thu. 03/26 14:30:00
context  ▰▰▱▱▱▱▱▱▱▱▱▱▱▱▱▱▱▱▱▱    8.0%
current  ▰▰▰▱▱▱▱▱▱▱▱▱▱▱▱▱▱▱▱▱   15.0%  ↻ 3h
weekly   ▰▰▱▱▱▱▱▱▱▱▱▱▱▱▱▱▱▱▱▱    9.0%  ↻ 4d 1h
```

## Requirements

- `jq`
- `git`
- A terminal that supports ANSI color codes

## Installation

1. Copy `statusline.sh` to your machine:

```bash
cp statusline.sh ~/.claude/statusline-command.sh
```

2. Add to `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "bash ~/.claude/statusline-command.sh"
  }
}
```

3. Restart Claude Code. The statusline should appear immediately.

## Customization

### Clock highlight hours

Edit the condition in `statusline.sh` to change when the clock turns yellow:

```sh
if [ "$clock_hour" -ge 17 ] && [ "$clock_hour" -lt 20 ]; then
```

### Progress bar style

Change the bar characters in the `make_bar()` function:

```sh
# Current: ▰▱
# Alternatives: █░  ▓░  ━─  ●○
```

### Bar width

Change the divisor in `make_bar()` - currently `$pct/5` for 20 chars. Use `$pct/10` for 10 chars.
