# Codex Account Switcher

A simple, cross‑platform CLI to manage multiple Codex/OpenAI accounts and switch between them while using the Codex CLI. It lets you keep multiple API keys/providers and quickly run Codex under a chosen profile.

## Features

- Multiple profiles (OpenAI, OpenRouter, Azure, custom base URL)
- Quick switch or run specific commands under a profile
- `env` output for shell `eval` exports
- Stores secrets in macOS Keychain or protected files on Linux/WSL

## Install

```bash
# From this repo directory
chmod +x codex-account-switcher/codexswitch.sh
# Optionally add to PATH
# macOS/Linux
ln -s "$PWD/codex-account-switcher/codexswitch.sh" /usr/local/bin/codexswitch || sudo ln -s "$PWD/codex-account-switcher/codexswitch.sh" /usr/local/bin/codexswitch
```

Dependencies: bash 4.4+, jq

## Quick Start

```bash
# Add a profile (interactive prompts)
codexswitch add

# List profiles
codexswitch list

# Switch active profile
codexswitch use my-openai

# Export env for current shell
# bash/zsh:
eval "$(codexswitch env)"

# Run Codex with a specific profile (without changing active)
codexswitch exec my-openai -- codex chat

# Or a convenience runner
codexswitch codex my-openai -- chat --model gpt-4o-mini
```

## Profiles

Each profile can include:
- OPENAI_API_KEY (required)
- OPENAI_BASE_URL (default: https://api.openai.com/v1)
- OPENAI_ORG_ID (optional)
- OPENAI_PROJECT (optional)
- Provider: openai | openrouter | azure | custom (affects prompts; env remains OpenAI-compatible)

On macOS, secrets are stored in Keychain. On Linux/WSL, they are written to `~/.codex-switcher/credentials/<profile>.json` with `chmod 600`.

## Commands

```text
codexswitch add                      Add a new profile (interactive)
codexswitch list                     List all profiles
codexswitch use <name>               Switch active profile
codexswitch current                  Show active profile
codexswitch env [<name>]             Print export commands for profile
codexswitch exec <name> -- <cmd..>   Run a command with profile env
codexswitch codex <name> -- <args..> Run Codex CLI with profile
codexswitch remove <name>            Remove a profile
codexswitch rename <old> <new>       Rename a profile
codexswitch rotate                   Switch to next profile
codexswitch help                     Show help
```

## Notes

- Codex typically reads OpenAI-compatible envs: `OPENAI_API_KEY`, `OPENAI_BASE_URL`, `OPENAI_ORG_ID`, `OPENAI_PROJECT`.
- For Azure, set `OPENAI_BASE_URL` to your Azure endpoint (e.g. `https://your-resource.openai.azure.com/openai/deployments/<deployment>`). If Codex requires additional vars, add them as custom extras in the profile and print them with `env`.

## Uninstall

```bash
rm -rf ~/.codex-switcher
rm -f /usr/local/bin/codexswitch
```

MIT licensed.
