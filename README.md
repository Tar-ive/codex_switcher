# Codex Account Switcher (API keys + OAuth) + Video Demo

A simple, cross‑platform CLI to manage multiple Codex/OpenAI “accounts” and run the Codex CLI under a selected profile. Supports:

- API‑key profiles (OpenAI/OpenRouter/Azure/custom base URL)
- OAuth login profiles by snapshotting/restoring `~/.codex` (no screen capture needed)
- An animated tutorial video (Remotion) in 16:9 and 9:16

## Features

- Manage profiles (name, base URL, API key, org, project, extras)
- Switch active profile (`use`, `env`, `exec`, `codex`)
- Snapshot/restore Codex OAuth sessions (`oauth-add`, `oauth-use`, `oauth-codex`)
- Optional router flow: point Codex at a local OpenAI‑compatible router
- Remotion project to render a polished, screen‑recording‑free walkthrough

## Requirements

- bash 4.4+
- jq
- Codex CLI installed/in PATH (or use `npx codex@latest`)
- Node 18+ for rendering the videos (Remotion)

## Install

```bash
# Clone this repo
git clone https://github.com/<your-user>/codex_switcher
cd codex_switcher

# Make the CLI available
chmod +x codex-account-switcher/codexswitch.sh
ln -s "$PWD/codex-account-switcher/codexswitch.sh" /usr/local/bin/codexswitch

# Install jq if needed
# macOS:  brew install jq
# Ubuntu:  sudo apt-get update && sudo apt-get install -y jq
```

## Usage — API‑key Profiles

```bash
# Add a profile (interactive prompts)
codexswitch add

# List & switch
codexswitch list
codexswitch use my-openai

# Export env to current shell (bash/zsh)
eval "$(codexswitch env)"

# Run Codex under a profile without changing the active one
codexswitch exec my-openai -- codex chat --model gpt-4o-mini

# Convenience runner
codexswitch codex my-openai -- chat --model gpt-4o-mini
```

Notes
- Profiles support providers: openai | openrouter | azure | custom.
- You can add extra env vars as JSON during `add` (e.g., proxies).

## Usage — OAuth Profiles (Codex login)

```bash
# 1) Login once via browser
codex login

# 2) Snapshot current ~/.codex
codexswitch oauth-add personal

# 3) Login to a different Codex account and snapshot it
codex login
codexswitch oauth-add work

# 4) Switch and run
codexswitch oauth-use work
codexswitch oauth-codex personal -- chat
```

What gets stored
- An archive of `~/.codex` in `~/.codex-switcher/oauth/<name>.tgz` (logs excluded)
- Metadata in `~/.codex-switcher/oauth_profiles.json`

Security notes
- `~/.codex-switcher` is created with restrictive permissions.
- Treat OAuth snapshots as sensitive.

## Optional — Router Flow

```bash
# Create a profile that points Codex to a local OpenAI-compatible router
codexswitch add
# Set OPENAI_BASE_URL = http://127.0.0.1:4567

# One-off run through that router
codexswitch exec router -- codex chat --model gpt-4o-mini
```

## Video — Render Animated Tutorial

A Remotion project is included to render a 16:9 and a 9:16 video that visually demonstrates:
- API‑key profiles, OAuth login flow (simulated), switching, and publishing with `gh`.

```bash
cd video/remotion
npm install

# Optional: pass your repo URL to the video
export CODEX_SWITCHER_REPO_URL="https://github.com/<your-user>/codex_switcher"

# Render 16:9 and 9:16 to /Users/tarive/video/out
npm run render:all
```

Outputs
- `/Users/tarive/video/out/codex_switcher_16x9.mp4`
- `/Users/tarive/video/out/codex_switcher_9x16.mp4`

## Troubleshooting

- Codex not found: Ensure `codex` is in PATH or use `npx -y codex@latest ...`.
- Permission denied linking to `/usr/local/bin`: retry with `sudo`.
- OAuth switch complains Codex is running: close Codex and retry.

## License

MIT
