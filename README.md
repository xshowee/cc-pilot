# CC Pilot

English | [简体中文](README.zh-CN.md)

Switch between your own Claude Code and ChatGPT subscription accounts on one Mac, and see each account's remaining usage in the menu bar.

> **Disclaimer**: cc-pilot is an independent open-source project. It is not affiliated with, endorsed by,
> or supported by Anthropic or OpenAI. Every account you manage with cc-pilot should belong to you. cc-pilot
> must not be used to share accounts with other people, or to get around the usage limits of a single account.

## What it does

Switching accounts in Claude Code normally means `/logout` and then `/login`: a browser sign-in every time, the previous account is signed out on this Mac, and different terminals can't use different accounts at the same time.

cc-pilot gives each account its own **profile**:

- **Profiles don't affect each other's sign-in.** Each profile keeps its own login, so switching never requires signing in again.
- **Switching only affects sessions started afterwards.** A running Claude Code keeps the profile it started with, so different terminals can use different accounts at the same time.
- **Use another profile in one terminal, once**: `CLAUDE_PROFILE=work claude`, without changing the current profile.
- **One shared working environment.** `CLAUDE.md`, skills, subagents, custom commands, plugins and project session history are shared by all profiles. Settings (`settings.json`) and prompt history (what ↑ recalls) are kept per profile.
- **Your existing setup is the default profile.** Your `~/.claude` stays exactly as it is, under the name `default`. Nothing is migrated.
- **No automatic switching, ever.** You always switch by hand.

### ChatGPT

cc-pilot manages the ChatGPT accounts you use through the `codex` command line tool and the ChatGPT desktop app in the same way. Claude Code and ChatGPT profiles are independent: each tool has its own current profile, and both tools may have a profile with the same name.

- **Each ChatGPT profile is its own `CODEX_HOME` directory**, with its own sign-in. Your existing `~/.codex` is the ChatGPT profile `default` and stays exactly as it is; other profiles live in `~/.codex-profiles/<name>/`.
- **Switching reaches the apps too.** After `ccp chatgpt use work`, `codex` sessions started afterwards use `work`, and so do apps opened afterwards from the Dock, Spotlight or `open` (the ChatGPT desktop app, Zed, …): cc-pilot sets `CODEX_HOME` in launchd's environment. A ChatGPT desktop app that is already running isn't quit or reopened: it keeps the old profile until you quit and open it again yourself. Sessions that are already running keep their profile.
- **Use another profile in one terminal, once**: `CODEX_PROFILE=work codex`, without changing the current ChatGPT profile.
- **One shared working environment.** Session history, `AGENTS.md`, skills, plugins and rules are shared by all ChatGPT profiles, so a local session started in one profile can be continued in another. Sign-in, settings (`config.toml`), prompt history and the desktop app's own state are kept per profile.

There are two equal ways to use it:

- **The `ccp` command line tool**: manage profiles and switch the current profile (`ccp chatgpt …` for ChatGPT).
- **The CC Pilot menu bar app**: everything `ccp` does, plus each account's usage, fetched when you click refresh.

### The menu bar app

- The menu bar shows one block per source, left to right: Claude Code, ChatGPT (once you have a `~/.codex` directory) and Antigravity (once you've added an account). Each block has an icon followed by two lines: the current profile's subscription tier (such as Max 5x or Pro; the profile name when the tier isn't known), and the remaining 5-hour usage of that profile's account ("—" until you refresh or a running session reports its usage). You can also make it show only an icon.
- In the gear menu, "Show Claude Code in the menu bar", "Show ChatGPT in the menu bar" and "Show Antigravity in the menu bar" hide a block (the last one shown can't be hidden). For ChatGPT the tier is the plan from the last refresh, otherwise the plan in the sign-in, otherwise the profile name. Antigravity shows the account read most recently: its plan without the "Google AI" prefix (such as Ultra), and the 5-hour window of the Gemini group (otherwise Argon, Carbon, then Claude and GPT); "—" when that account hasn't been added.
- The panel lists Claude Code profiles first and ChatGPT profiles below them, separated by each tool's icon; the ChatGPT part only appears when `~/.codex` exists. Each profile shows the signed-in account's email first and the profile name below it, together with the organization and subscription tier (for ChatGPT, the plan). Profiles that aren't signed in show "Not signed in"; when two profiles are signed in to the same account, the list says "Same account as …". For ChatGPT, the same account means the same user in the same workspace. A ChatGPT profile signed in with an API key says so and shows no usage.
- Click a profile to make it the current profile, exactly like `ccp use` or `ccp chatgpt use`. Switching ChatGPT profiles never quits or reopens the ChatGPT desktop app: if it's running, it keeps the old profile until you quit and open it again yourself. To add or delete a profile, the app opens Terminal and runs `ccp add` / `ccp rm` (`ccp chatgpt add` / `ccp chatgpt rm` for ChatGPT), so the flow is identical to the command line. Changes made with `ccp` show up in the app right away.
- Usage: click "Refresh All" (both tools), or the refresh button next to one account, to get the **remaining** percentage and reset time of the 5-hour window and the weekly window for all models. Expand a Claude Code account to see weekly windows per model and extra usage.
  - Every number is the percentage left, not the percentage used shown by Claude Code's `/usage`.
  - Colors follow the percentage left: red at 20% or less, amber at 50% or less, green otherwise.
  - Every number shows when it was fetched and turns gray after 30 minutes. Windows past their reset time show "Reset, refresh to update".
  - While a `claude` session is running, the 5-hour and all-models weekly numbers of its account update live from the usage Claude Code itself receives (passed on by its status line), with no extra request. Likewise, while a `codex` session or a session in the ChatGPT desktop app is running, its account's 5-hour and weekly numbers update live from the usage codex writes to its session transcript; when the app launches, it also restores each account's most recent numbers from the local transcripts (grayed out as usual when old), without waiting for a session to run again. When live and refreshed numbers describe the same window, the higher usage wins; a window with a later reset time replaces an older one.
  - Profiles signed in to the same account are fetched only once.
  - A profile whose short-lived credential has expired shows **Needs renewal**: open that profile's `claude` once (for ChatGPT, `codex` or ChatGPT in that profile) to restore it. The app sends no request and never renews anything itself. A Claude Code profile whose credential can no longer be renewed shows **Needs to sign in again**.
- Token usage: hover over an account in the panel to see, on its left, how many tokens this Mac has used on that account (input, output, cache write and cache read, broken down by model) in the current 5-hour window, the current weekly window and since a starting point, with a 24-hour and 30-day history. Claude Code's numbers are read from its local session transcripts; ChatGPT's from codex's session transcripts in `~/.codex/sessions` and `~/.codex/archived_sessions`, desktop app sessions included; Antigravity's from the running desktop app's local interface (only after you add an Antigravity card, see below). Clearing moves the starting point to now, for one account or (from the settings menu) all of them, ChatGPT and Antigravity accounts included; Claude Code's, codex's and Antigravity's files are never touched. Token usage is not the same thing as usage limits and can't be converted into them.
  - ChatGPT session history is shared by all profiles, so each usage event is counted once, even when a session is resumed or forked. A session is credited to the profile whose `CODEX_HOME` the codex process writing it has, otherwise to the profile whose prompt history (`history.jsonl`) has it. If neither is found within an hour, the session is credited to the account that created it (the user recorded in the session transcript), but only when that user matches exactly one account among your profiles (the same user in the same workspace counts as one); when it matches none or more than one, the session is left out rather than counted against the wrong account. Sessions previously left out are credited the same way. The catch: if a shared session is continued in a profile signed in to a different user while CC Pilot isn't running, the continued part is counted against the account that created the session.
- Antigravity: choose Antigravity under "Add Profile…" in the panel and enter a Google account's email (adding doesn't read Antigravity); you can add several. The panel shows an Antigravity section above Kimi Code with one card per added account. Like Kimi Code, Antigravity is usage-and-stats-only: there are no profiles to switch. It is shown in the menu bar (see above). Click "Refresh All" or a card's refresh button while `Antigravity.app` is running to force a fresh read of its email, plan (such as Google AI Ultra) and each model group's remaining percentages and reset times; in addition, once at least one Antigravity card is added, desktop conversation activity passively updates the signed-in account's quota (with a 3-minute cooldown and without forcing a cache bypass, silently keeping old snapshots on error), with zero background polling when idle or when no cards exist. Because the desktop app signs in to one account at a time, cc-pilot keeps each added email's last snapshot: the most recently read account looks normal, the others are grayed out with their read time, and un-added emails never auto-create cards or save quota snapshots (they only update which email was last read so added cards gray out accurately). Hover over a card to see each group's quota rings alongside that email's token usage flyout:
  - **3-kind token usage & aligned windows**: shows `Input`, `Output`, and `Cache Read` (hiding `Cache Write`, which Antigravity doesn't report), model breakdown, 24-hour and 30-day history, and per-email "Clear Cumulative". The `5h` and `week` windows align with the first matching quota pool's `resetTime` chosen in `Gemini -> Argon -> Carbon -> Claude & GPT` order (falling back to rolling 5-hour / 7-day windows when unavailable).
  - **API-equivalent USD cost & cache savings**: estimated dynamically at query time for `5h`, `week`, `cumulative`, and each model row from a static pricing catalog bundled with the app; uncatalogued models keep full token counts and shares and are omitted from USD totals with a note rather than fabricated as `$0`.
  - **In-memory live generation speed**: for the currently signed-in online account (never on grayed-out old snapshots), shows a compact single-line live speed indicator (`tok/s`, `TTFT`, and session average) from valid completed steps in its latest active root conversation (including subagents). It stays in memory only, is unaffected by period tabs, and hides when Antigravity is offline, viewing another account, or no valid samples exist.
  - Deleting a card deletes its saved quota snapshot; the account doesn't come back unless you add it again. See "Network and privacy" for what it reads locally.
- The interface is in English or Simplified Chinese, following your system language. It lives only in the menu bar, with no Dock icon. "Launch at Login" is available and off by default.

## Network and privacy

CC Pilot only connects to these six addresses (when Antigravity cards are added or refreshed, it also calls the Antigravity desktop app's own interface on this Mac, see below):

| Address | When |
| --- | --- |
| Claude Code usage API `https://api.anthropic.com/api/oauth/usage` | **Only when you click** "Refresh All" or an account's refresh button. Launching the app, opening the panel and switching profiles send no request. Requests honestly identify themselves with `User-Agent: cc-pilot/<version>` and do not pretend to be the official client. |
| ChatGPT usage API `https://chatgpt.com/backend-api/wham/usage` | Same as above: **only when you click** "Refresh All" or a ChatGPT account's refresh button. The request carries only the profile's access token (`Authorization`), its workspace ID (`ChatGPT-Account-Id`) and `User-Agent: cc-pilot/<version>`. |
| Kimi Code usage API `https://api.kimi.com/coding/v1/usages` | Only if you added a Kimi Code account, and again **only when you click** "Refresh All" or a Kimi Code account's refresh button. The request carries only that account's API key (`Authorization`) and `User-Agent: cc-pilot/<version>`. |
| Kimi Code model list API `https://api.kimi.com/coding/v1/models` | Right after the usage request in the previous row, carrying likewise only that account's API key and `User-Agent: cc-pilot/<version>`. Not requested when the usage request was rejected, rate-limited or couldn't reach the server. |
| Kimi Code account info API `https://api.kimi.com/coding/v1/me` | Like the model list, right after the usage request. Only the plan name and user ID are read; personal details such as the nickname and phone number are neither read nor stored. |
| Update feed `https://raw.githubusercontent.com/xshowee/cc-pilot/main/appcast.xml` | Fetched by [Sparkle](https://sparkle-project.org): once a day while "Automatically Check for Updates" is on (the default), which can happen shortly after launch when the last check was more than a day ago; and immediately when you click "Check for Updates…". No system information is sent. |

When you choose to install an update, Sparkle downloads the new DMG from this repository's GitHub Releases. To turn off automatic checks, uncheck "Automatically Check for Updates" in the gear menu at the bottom right of the panel.

- **No usage data is collected.** No crash reports, no analytics or telemetry of any kind.
- **The app only reads Claude Code's and ChatGPT's credentials.** Claude Code's credentials are in the keychain: the app reads them through the system's own `/usr/bin/security`. ChatGPT's credentials are in each ChatGPT profile's `auth.json`: the app reads the email, plan, user and workspace IDs and when the access token expires. Either way, a token is kept in memory only for a single request and never written to logs, cache files or error messages.
- **The Kimi Code API key is the only credential cc-pilot stores itself.** Kimi Code is usage-only: there are no profiles to switch. Choose Kimi Code under "Add Profile…" in the panel and enter a name and an API key created in the Kimi Code console; you can add several. The key is saved in your login keychain (one item per account, named `cc-pilot Kimi Code API key`), read only when you refresh that account's usage or click "Copy API Key" on its card, and likewise never written to logs, cache files or error messages. A copied key stays on this Mac's clipboard (it isn't synced to your other devices through Universal Clipboard) and is marked as concealed, so clipboard managers that follow the nspasteboard.org conventions don't record it; after 1 minute, or when the app quits, the clipboard is cleared if it still holds the key. Deleting the account in the panel deletes the key from the keychain. Hover over a Kimi Code card to show its base URLs (Anthropic-compatible and OpenAI-compatible, with copy buttons) and the models the key can use (name, model ID, context length, reasoning effort) on the left; the model list is fetched when you refresh that account and kept in memory only. After a refresh, the card also shows the plan name (such as Moderato), and two keys of the same Kimi account are marked "Same account as …"; their usage is still shown separately. The plan's expiry date can't be fetched with an API key, so you can enter it yourself from the subscription page on kimi.com (the calendar button on the card, or its context menu); it's saved in the app's preferences. The card shows the date, turning amber within 7 days of expiry and red once expired. No system notification is sent.
- **Antigravity: your Google credentials are never read or stored, and cc-pilot never contacts Google itself.** When **no** Antigravity card has been added, cc-pilot performs zero Antigravity activity: it does not watch `~/.gemini/antigravity/conversations`, does not inspect `language_server` processes or `~/.gemini/antigravity/daemon/hub_*.json`, and sends no local RPCs. Only once you've added at least one Antigravity card (and stopped immediately when the last card is removed) does the app watch `~/.gemini/antigravity/conversations` via FSEvents for `Antigravity.app` desktop conversation activity (no timed background polling, and Antigravity CLI and IDE plugins are not touched). When conversation files change or when you click refresh, it finds the Antigravity desktop app's running language server (a process named `language_server` inside `Antigravity.app`), reads its `csrfToken` and plain `httpPort` (by `pid`) from `~/.gemini/antigravity/daemon/hub_*.json` first—falling back on older versions to reading its launch arguments for `--csrf_token` and listing the TCP ports it listens on—and calls its local Connect RPC interface over plain HTTP at `127.0.0.1` (`GetUserStatus`, `GetAllCascadeTrajectories`, `GetCascadeTrajectory`, and `RetrieveUserQuotaSummary`) with that token in the `X-Codeium-Csrf-Token` header. HTTPS ports and self-signed certificates are not used. The token is kept only in memory (cached with the active handle while watching, re-probed only if an RPC fails) and never written to disk, logs or error messages. Manual refreshes send `RetrieveUserQuotaSummary` with `forceRefresh: true` so the desktop app queries Google once, as itself. Passive quota updates triggered by active conversation events enforce a 180-second (3-minute) cooldown and send `{}` without `forceRefresh`, preferring `language_server`'s ~3-minute local cache—however, if that local cache has expired during an active conversation, a passive call can still cause the desktop app to perform an upstream query at most once every 3 minutes (zero traffic when idle or when no cards are added). From the replies cc-pilot reads only the signed-in email, plan tier, model configs, quota groups, and finalized step token/timing fields; names, profile pictures, and conversation message text are neither read nor stored. When Antigravity isn't running, nothing is sent. Each email you added and its last reading (usage, plan and when it was read; no credentials) is saved as a snapshot in `~/Library/Application Support/cc-pilot/antigravity-snapshots.json`, and deleting a card deletes its snapshot; un-added online emails never auto-create cards or save quota snapshots (they only update which email was last read), while their attributed token counts are still recorded under `antigravity:<lowercased-email>` in `token-usage.sqlite` so history is ready if you add that email later. Live generation speed stays in memory only and is never persisted to disk.
- **cc-pilot never writes or renews Claude Code's or ChatGPT's credentials.** Renewal is always done by Claude Code or codex itself. Credentials are only removed by the tools themselves when signing out: in Claude Code you run `/logout` (`ccp rm` opens Claude Code for you to do it); `ccp chatgpt rm`, after you confirm, runs `codex logout` in that profile. Neither command deletes a profile whose credentials are still there.
- `ccp` doesn't read credentials, it only checks whether they exist: `ccp rm` whether the profile's keychain item is still there (without reading its contents), `ccp chatgpt add` and `ccp chatgpt rm` whether the profile's `auth.json` is.
- Reading Claude Code's credentials should never show a keychain access prompt. If one ever appears for `Claude Code-credentials`, don't click "Allow": it means cc-pilot is incompatible with your Claude Code version, and the app will tell you so. (An app you build from source is signed differently after every rebuild, so reading `cc-pilot Kimi Code API key` may ask you to allow access again; that is expected.)
- **Processes.** To tell which ChatGPT profile a running session belongs to, the app looks at your own processes whose name starts with `codex`: it reads each one's environment once and keeps only `CODEX_HOME`, and it lists the files they have open. It uses the same system interfaces as `lsof` (libproc and sysctl) and doesn't run any program for this. To find out whether a profile is still in use, `ccp chatgpt rm` runs `ps -A -E` once and only looks for `codex` processes and the ChatGPT desktop app whose `CODEX_HOME` is that profile. Nothing else from a process's environment is kept. When refreshing Antigravity or while Antigravity conversation watching is active (only when at least one Antigravity card exists), the app looks the same way for processes named `language_server` inside `Antigravity.app`, reads `csrfToken` and `httpPort` for matching `pid`s from `~/.gemini/antigravity/daemon/hub_*.json` first (falling back to `--csrf_token` in their launch arguments and listing their listening ports), keeping only the token in memory (see above).

## What it touches

| Location | What cc-pilot does |
| --- | --- |
| `~/.zshrc` | With your consent, appends **one line** at the end (see "Install" below). Running it again never adds a second line; uninstalling removes only that line. Nothing else in the file is touched. |
| `~/.cc-pilot/` | Where the `ccp` command and the `claude` and `codex` wrapper functions are installed. The app installs and updates it. |
| `~/.claude-profiles/` | Every profile other than the default one, one directory each (`~/.claude-profiles/<name>/`), plus the file recording the current profile, `~/.claude-profiles/active`, and `~/.claude-profiles/.live-quota/`, where the status line hand-off leaves the latest live quota of each profile. |
| `~/.claude/`, `~/.claude.json` (default profile) | **Read only.** When a profile is created, its MCP servers and project trust settings are copied from `~/.claude.json` and its settings from `~/.claude/settings.json`; the new profile's shared resources are symlinks into `~/.claude/`; the app reads account info (email, organization, tier) from `.claude.json` to display it. |
| Keychain | Claude Code's credentials are **read only**. Only when you add a Kimi Code account does cc-pilot write items of its own, `cc-pilot Kimi Code API key` (one per account). See "Network and privacy" above. |
| `~/.codex-profiles/` | Every ChatGPT profile other than the default one, one directory each (`~/.codex-profiles/<name>/`, its `CODEX_HOME`), plus the file recording the current ChatGPT profile, `~/.codex-profiles/active`. A new profile starts with a `config.toml` and symlinks into `~/.codex/`; its `auth.json` is written by `codex login`. |
| `~/.codex/` (default ChatGPT profile) | cc-pilot doesn't change the default profile's sign-in, settings or files. `ccp chatgpt add` creates `~/.codex/` and the shared directories in it (`sessions`, `archived_sessions`, `thread-writer-locks`, `.tmp`, `skills`, `plugins`, `rules`) when they're missing, and copies its `config.toml` into the new profile. After that, codex running in other profiles writes here too: its session databases through `sqlite_home` in the profile's `config.toml`, and its session files through the symlinks. The app reads the session transcripts in `sessions` and `archived_sessions`, and each ChatGPT profile's `auth.json` and `history.jsonl`. |
| launchd environment variable `CODEX_HOME` | `ccp chatgpt use` sets it with `launchctl setenv` to the current ChatGPT profile's directory, so apps opened afterwards use that profile; switching to `default` removes it with `launchctl unsetenv`. It lasts until you log out or restart; the app sets it again for the current ChatGPT profile each time it launches (only once `~/.codex-profiles/` exists). No LaunchAgent is installed. |
| ChatGPT background service | `ccp chatgpt rm`, after you confirm, stops the desktop app's background service for that profile (the `codex app-server` the app installs under the profile's `packages/app-server-daemon/` and leaves running after it quits) with a normal termination signal. No other process is ever stopped: any other `app-server` (for example the one an IDE's Codex extension runs) counts as the profile being in use. |
| `~/.gemini/antigravity/conversations` | Watched via FSEvents (**read only**, no files modified) **only** when at least one Antigravity card is added, and stopped immediately when the last card is removed. Antigravity CLI and IDE plugins are not touched. |
| `~/.gemini/antigravity/daemon/hub_*.json` | **Read only**, and **only** when refreshing Antigravity or while at least one Antigravity card is added and conversation watching is active. Reads `pid`, `csrfToken`, and plain `httpPort` to locate the running desktop `language_server` (never modified or written to disk). |
| `~/Library/Application Support/cc-pilot/` | The app's shared token usage ledger (`token-usage.sqlite`) for Claude Code, ChatGPT, and Antigravity: token counts per account and model, how far Claude/ChatGPT transcripts have been read, and session ownership mappings (`antigravity_sessions` for Antigravity). No conversation content. Also the Antigravity snapshots (`antigravity-snapshots.json`): the last usage, plan and read time of each email you added, and the last email read. No credentials. |
| Antigravity desktop app | Never modified, started or stopped. Only when at least one Antigravity card is added (for conversation-activity watching) or when refreshing Antigravity, its `language_server` daemon metadata (`~/.gemini/antigravity/daemon/hub_*.json`, falling back to `--csrf_token` in launch arguments) is read and its local interface at `127.0.0.1` is called. See "Network and privacy" above. |
| Terminal | When you add or delete a profile in the app, it opens a new Terminal window to run `ccp add` / `ccp rm` (or `ccp chatgpt add` / `ccp chatgpt rm`). macOS asks once whether CC Pilot may control Terminal; if you'd rather not allow it, the app gives you the command to copy and run yourself. |

cc-pilot does **not**:

- modify or replace the Claude Code or codex executable. The wrappers call the real ones with `command claude` / `command codex`, and their auto-updates keep working;
- change anything in the default profiles, or migrate them (`ccp chatgpt add` only creates missing shared directories in `~/.codex`, see above);
- write, copy or renew `auth.json`;
- interfere with other Claude Code wrapper functions or aliases already in your `~/.zshrc`;
- change anything about `claude` while you only have the default profile, or while the default profile is current, other than the live quota hand-off: the wrapper adds a `--settings` override that points Claude Code's status line at `ccp statusline`, which passes your own status line through unchanged. It changes no `settings.json`; turn it off in the app's settings and `claude` behaves exactly as before;
- change anything about `codex` while the default ChatGPT profile is current and you haven't set `CODEX_HOME`: the wrapper just runs `command codex`.

Note that shared resources are symlinks. When you install a skill or plugin in any profile, it changes the copy in `~/.claude/` (or `~/.codex/` for ChatGPT), which all of that tool's profiles see. Settings aren't a shared resource: when Claude Code changes a setting in a profile (for example with `/model` or `/advisor`), only that profile is affected; the same goes for each ChatGPT profile's `config.toml`.

## Requirements

- macOS 13 or later, Apple Silicon or Intel.
- zsh (the default shell on macOS).
- Claude Code installed, with `claude` runnable from zsh.
- For ChatGPT profiles: the Codex CLI installed, with `codex` runnable from zsh (`ccp chatgpt add` and `ccp chatgpt rm` run `codex login` and `codex logout`). The ChatGPT desktop app is optional.

## Install

1. Download `CCPilot-<version>.dmg` from [GitHub Releases](https://github.com/xshowee/cc-pilot/releases/latest). The app is signed with a Developer ID and notarized by Apple.
2. Open the DMG, drag CC Pilot into **Applications**, and launch it.
3. On first launch the app explains and asks whether to set up zsh. Choose "Add to ~/.zshrc": the app installs `ccp` and the `claude` and `codex` wrapper functions into `~/.cc-pilot/`, then adds this line to the end of `~/.zshrc`:

   ```zsh
   source "$HOME/.cc-pilot/cc-pilot.zsh"  # cc-pilot
   ```

   "Not Now" changes no files; you can start again later from the gear menu at the bottom right of the panel › "Set Up zsh Integration…".
4. Open a new terminal window (or run `source ~/.zshrc` in an open one) and `ccp` is ready.

Each time the app is updated, it updates `~/.cc-pilot/` to the new version without asking, and without touching `~/.zshrc` again.

**Command line only, without the app**: copy this repository's `shell/` directory to `~/.cc-pilot/`, then run `~/.cc-pilot/bin/ccp init`. It shows the line it will add and asks first; only `y` writes it.

## Getting started

```zsh
ccp add work        # create profile "work" and go straight into its Claude Code to onboard and sign in; exit when done
ccp use work        # switch: claude sessions started from now on use "work"
claude              # in a new terminal, this is the "work" account
ccp use default     # switch back to your original setup

CLAUDE_PROFILE=work claude   # use "work" just this once, in this terminal, without changing the current profile
```

A new profile's first launch goes through Claude Code's own onboarding and sign-in, just like a fresh install. Only the new profile is signed in to the new account; the default profile's sign-in is unaffected.

`claude` picks the profile in this order, highest first:

1. `CLAUDE_CONFIG_DIR` is already set in the environment: cc-pilot stays out of the way and runs Claude Code unchanged.
2. `CLAUDE_PROFILE` is set: use that profile.
3. Otherwise use the current profile.

If the current profile points to a profile that no longer exists, `claude` stops with an error that explains how to fix it. It never silently falls back to the default profile, so you don't spend the wrong account's usage without knowing.

ChatGPT works the same way (`ccp codex …` is the same as `ccp chatgpt …`):

```zsh
ccp chatgpt add work         # create ChatGPT profile "work" and run `codex login` in it
ccp chatgpt use work         # switch: codex sessions and apps opened from now on use "work"; a running ChatGPT picks it up once you reopen it
CODEX_PROFILE=work codex     # use "work" just this once, in this terminal, without changing the current ChatGPT profile
ccp chatgpt use default      # switch back to ~/.codex
```

`codex` picks the ChatGPT profile in this order, highest first:

1. `CODEX_PROFILE` is set: use that profile.
2. `CODEX_HOME` is set in the environment to a directory of your own (not `~/.codex` and not inside `~/.codex-profiles/`): cc-pilot stays out of the way and runs codex unchanged.
3. Otherwise use the current ChatGPT profile. A `CODEX_HOME` that points at `~/.codex` or into `~/.codex-profiles/` is treated as left over from cc-pilot (a terminal opened from the Dock inherits it from launchd, possibly from before you switched) and replaced.

As with `claude`, a profile that doesn't exist is an error; `codex` doesn't start and never falls back to the default profile.

## `ccp` commands

| Command | What it does |
| --- | --- |
| `ccp ls` | List all profiles, with `*` before the current one. The first line is always `default`. |
| `ccp current` | Print only the current profile's name, for scripts and prompts. Reads the current profile only, ignoring `CLAUDE_PROFILE`. |
| `ccp use <name>` | Switch the current profile; `ccp use default` switches back to the default profile. Only affects sessions started afterwards. |
| `ccp add <name>` | Create a profile and go straight into its Claude Code to onboard and sign in. Doesn't change the current profile. Claude Code starts in an empty directory reserved for ccp inside the profile directory (`.ccp-workdir`), not in your current directory; if it asks whether to trust that directory, it's safe to answer Yes, and `ccp rm` won't ask again for this profile. |
| `ccp rm <name>` | Delete a profile: asks for confirmation, opens that profile's Claude Code for you to run `/logout` and exit, and deletes it only once it's confirmed signed out. The default profile and the current profile can't be deleted. Claude Code starts in the profile's `.ccp-workdir` here too, which is deleted along with the profile. |
| `ccp chatgpt ls` | List all ChatGPT profiles (`~/.codex` is `default`, others live in `~/.codex-profiles/`), with `*` before the current one. `ccp codex ls` is the same. |
| `ccp chatgpt use <name>` | Switch the current ChatGPT profile: new `codex` sessions and apps opened afterwards (ChatGPT, Zed, …, via `launchctl setenv CODEX_HOME`) use it. Never quits or reopens the ChatGPT desktop app; if it's running, quit and reopen it yourself to use the new profile. For one terminal only: `CODEX_PROFILE=<name> codex`. |
| `ccp chatgpt add <name>` | Create a ChatGPT profile and run `codex login` in it. Its `config.toml` starts as a copy of `~/.codex/config.toml` (pointing `sqlite_home` at `~/.codex`), and sessions, `AGENTS.md`, skills, plugins and rules are symlinks into `~/.codex`, so all profiles share them; sign-in and settings are per profile. If sign-in doesn't finish, the profile is kept and ccp prints the command to sign in later. Doesn't change the current ChatGPT profile. |
| `ccp chatgpt rm <name>` | Delete a ChatGPT profile. The default profile, the current one, and the one `launchctl` still points apps at can't be deleted, and neither can a profile still in use: if a `codex` process, any other `app-server` process (such as an IDE's Codex extension) or the ChatGPT desktop app runs with that profile's `CODEX_HOME`, it lists them and stops before asking. Otherwise it asks for confirmation, stops the desktop app's background service for that profile (the `codex app-server` under the profile's `packages/app-server-daemon/`) if it's running, runs `codex logout` in the profile, and deletes it only once `auth.json` is gone. Only the profile's own files are deleted; the shared sessions, skills and so on in `~/.codex` stay. |
| `ccp init [--yes]` | Set up zsh: with your consent, add the line to the end of `~/.zshrc`; `--yes` skips the question. Does nothing if it's already there. |
| `ccp uninstall` | Remove the line `ccp init` added from `~/.zshrc`, leaving everything else as it was. |

Profile names, for both tools, may contain only letters, digits, `.`, `_` and `-`, and must start with a letter or digit. `default` and `active` are reserved.

## Known limitations

- **What switching doesn't reach**: switching works through the `claude` wrapper function in zsh, so Claude Code started any other way isn't affected and always uses the default profile. That includes:
  - IDE plugins (for example Claude Code in VS Code or JetBrains);
  - Claude Desktop;
  - shells other than zsh (bash, fish, …).
- **ChatGPT apps follow launchd, which forgets on restart.** After you restart your Mac or log in again, apps opened before CC Pilot runs use the default ChatGPT profile, until CC Pilot launches (or you run `ccp chatgpt use`) and sets `CODEX_HOME` again; turning on "Launch at Login" keeps that gap short. Programs that were already running when you switched (an editor, a shell other than zsh, …) keep the `CODEX_HOME` they started with; only `codex` in zsh goes through the wrapper, which always uses the current profile.
- **The ChatGPT desktop app uses one account at a time.** After switching ChatGPT profiles, quit and reopen it yourself (interrupting tasks in progress) before it uses the new profile.
- **Shared ChatGPT sessions have limits.** Only local sessions are shared: ChatGPT's regular chats are stored online with each account. The desktop app's sidebar groups sessions into projects per profile, so a session started in another profile shows up under recent sessions rather than under its project. Upstream Codex may make `codex resume` list only the current account's sessions; cc-pilot won't work around that.
- **MCP servers and project trust settings are copied once, at creation.** `ccp add` copies only `mcpServers` (user-level MCP servers) and `projects` (project trust settings) from the default profile's `~/.claude.json` as the new profile's starting point. After that each profile changes on its own; they are not kept in sync. An MCP server added to the default profile later won't appear in profiles that already exist, and vice versa. Connectors configured in your claude.ai account follow the account and aren't part of the copy.
- **Settings are copied once, at creation.** `ccp add` copies the default profile's `~/.claude/settings.json` as the new profile's starting settings (`ccp chatgpt add` does the same with `~/.codex/config.toml`). After that each profile changes on its own: a theme, status line or hook changed in one profile doesn't reach the others. This lets profiles on different subscription tiers use different models and advisors. Plugins are shared, but whether a plugin is enabled is part of each profile's settings: a plugin installed and enabled in one profile has to be enabled again with `/plugin` in the others.
- **Profiles can't be renamed.** The keychain item holding a profile's credentials is named after the profile directory's path, so renaming would lose the sign-in. To change a name: `ccp add` a profile with the new name and sign in, then `ccp rm` the old one (which walks you through signing out first).
- **It depends on Claude Code internals.** How keychain items are named, the structure of account info in `.claude.json`, and the usage API's address and fields are undocumented; cc-pilot follows the actual behavior of Claude Code 2.1.309. If a Claude Code update breaks compatibility, the app says "Incompatible with the current Claude Code version" or "The usage API may have changed. Please update cc-pilot." instead of showing a guessed number.
- **The Kimi Code usage and model list APIs are experimental.** They are undocumented; cc-pilot follows the actual responses as of 2026-11-10 and 2026-11-11. If the usage format changes, the app says "The usage API may have changed. Please update cc-pilot."; if the model list can't be fetched, the panel shows the last list fetched. Kimi Code has no live quota and isn't shown in the menu bar. Two keys of the same Kimi account are only recognized after they've been refreshed.
- **Antigravity relies on the desktop app's undocumented internals.** The process and argument names, daemon metadata (`~/.gemini/antigravity/daemon/hub_*.json`, introduced in Antigravity 2.34.0), local interface, and response format follow Antigravity 2.32.1–2.34.0 with a Google AI Ultra account, as of 2026-11-14 and 2026-11-21; other plans (such as Google AI Pro) may group their windows differently, and groups and windows are shown as the app returns them. An Antigravity update may change all of this; manual refreshes then say the usage API may have changed instead of showing a guessed number (passive updates stay silent and keep existing snapshots). Only `Antigravity.app` desktop sessions are covered (not Antigravity CLI or IDE plugins), and only the account signed in to the app can be refreshed while the app is running; the others keep their last snapshot.
- **Antigravity cost estimates use a bundled static pricing table.** API-equivalent USD cost and cache savings are computed dynamically from a static pricing catalog built into the app (no remote price fetches or user-editable price config). Newly released or uncatalogued models still display their full token counts and shares, while USD totals omit them (with an excluded-model note) instead of fabricating `$0`.
- **Antigravity offline sessions completed before watching starts are unattributed.** Antigravity's local transcripts do not record the model or account email, so token usage can only be read from the running desktop app's `language_server`. Any unbound session whose steps finished before the Antigravity watcher started (beyond a 30-second startup clock tolerance) is recorded as `unattributed` rather than backfilled across accounts, ensuring historical work from another account is never miscredited.
- **It depends on Codex internals too.** The structure of `auth.json`, the ChatGPT usage API and the session transcript format are undocumented; cc-pilot follows the ChatGPT desktop app 26.1027 and the Codex CLI 0.153.4. If an update breaks compatibility, the app says "Incompatible with the current ChatGPT version" or that the usage API may have changed.
- The ChatGPT desktop app and Zed (codex-acp) don't write `history.jsonl`. Their sessions that run while CC Pilot isn't running have neither a writing process nor a `history.jsonl` entry, so they are counted against the account that created the session; only when the creator matches none or more than one of your accounts is their token usage not counted.
- Usage isn't available when signed in with an API key (Claude Code or ChatGPT) or a long-lived token from `setup-token`.

## Uninstall

1. (Optional) If you no longer need the other profiles, switch back with `ccp use default`, then delete each one with `ccp rm <name>` (the current profile can't be deleted). Each profile is signed out first, so no valid credentials are left in the keychain.
2. If you've used ChatGPT profiles, run `ccp chatgpt use default`: it also removes `CODEX_HOME` from launchd's environment, so apps opened afterwards use `~/.codex` again. (Optional) Then delete the other ChatGPT profiles with `ccp chatgpt rm <name>`; each is signed out with `codex logout` first.
3. Run `ccp uninstall` (or use the gear menu at the bottom right of the panel › "Remove zsh Integration…") to remove the line from `~/.zshrc`.
4. Quit CC Pilot and delete it from **Applications**.

The default profiles (`~/.claude`, `~/.claude.json` and `~/.codex`, and their sign-ins) are never affected. After uninstalling, `claude` and `codex` in a new terminal behave exactly as they did before cc-pilot was installed.

To remove every trace, you can also delete by hand:

- `~/.cc-pilot/`: `ccp` and the wrapper functions (`ccp uninstall` keeps it);
- `~/.claude-profiles/`: the other profiles and the current-profile record. If you delete it without running `ccp rm` first, those profiles' credentials stay in the keychain (items named `Claude Code-credentials-` followed by 8 hex digits); you can delete them in Keychain Access;
- the keychain item named `cc-pilot Kimi Code API key`: only there if you added Kimi Code accounts. Delete those accounts in the panel before uninstalling, or delete the items in Keychain Access;
- `~/.codex-profiles/`: the other ChatGPT profiles and their current-profile record. Deleting it without running `ccp chatgpt rm` first deletes those profiles' `auth.json` without signing out with codex. Sessions they started stay in `~/.codex`, which they share;
- `~/Library/Application Support/cc-pilot/`: the token usage ledger and the Antigravity snapshots;
- the app's preferences: `defaults delete com.ccpilot.app`.

## Building from source

Requires Xcode or the Command Line Tools (`swiftc`). No Xcode project is needed:

```zsh
./scripts/check.sh        # all checks: zsh syntax, shell black-box tests, the app core's check program, app type-check
./scripts/build-app.sh    # development build for this Mac's architecture, ad-hoc signed → build/CC Pilot.app
open "build/CC Pilot.app"
```

The first build downloads a pinned version of Sparkle into `build/deps/` and verifies its SHA-256; later builds stay offline. Layout:

```
shell/          zsh wrapper functions and ccp (installed as-is to ~/.cc-pilot/, see shell/README.md)
Sources/Core/   app core for both tools: profiles, switching, credential reading, usage fetching and parsing, token usage (no UI)
Sources/App/    SwiftUI menu bar interface
Resources/      Info.plist, localized strings, entitlements, tool icons
tests/          shell black-box tests, the app core's check program, fake claude / codex / security / launchctl / osascript / open / ps
docs/           design decisions (docs/adr/) and the release process (docs/release.md)
```

Terminology is in [GLOSSARY.md](GLOSSARY.md), design decisions in [docs/adr/](docs/adr/), and signing, notarization and releasing in [docs/release.md](docs/release.md) (all in Chinese).

## License

[MIT](LICENSE)
