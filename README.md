<p align="center">
  <img src="assets/hero.png" alt="Session — Investigating your Claude Code and Cursor sessions" width="720" />
</p>

<h1 align="center">SESSION</h1>

<p align="center">
  <strong>Investigating your Claude Code &amp; Cursor sessions.</strong><br/>
  A native macOS companion that lets you browse sessions, explore diffs, and re-run commands — with a one-click switch between Claude Code and Cursor.
</p>

<p align="center">
  <a href="#features">Features</a> &bull;
  <a href="#capabilities">Capabilities</a> &bull;
  <a href="#getting-started">Getting Started</a> &bull;
  <a href="#architecture">Architecture</a> &bull;
  <a href="#contributing">Contributing</a> &bull;
  <a href="#roadmap">Roadmap</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-macOS%2014%2B-black?style=flat-square" alt="Platform" />
  <img src="https://img.shields.io/badge/swift-6-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift 6" />
  <img src="https://img.shields.io/badge/license-MIT-green?style=flat-square" alt="MIT License" />
  <img src="https://img.shields.io/badge/PRs-welcome-E8A642?style=flat-square" alt="PRs Welcome" />
  <img src="https://img.shields.io/github/stars/DoAutumn/session?style=flat-square&color=E8A642&label=stars" alt="GitHub Stars" />
</p>

<p align="center">
  No login. No tracking. No analytics. No BYOK. No extra cost. Works offline. Less than 6 MB.
</p>

---

<p align="center">
  <a href="https://youtu.be/JLvNSRZrxdo">
    <img src="https://img.youtube.com/vi/JLvNSRZrxdo/maxresdefault.jpg" alt="Session Demo Video" width="720" />
  </a>
  <br/>
  <sub>Click to watch the demo on YouTube</sub>
</p>

---

## The Story

Session started as a weekend companion for Claude Code, then grew into a dual-provider browser for both **Claude Code** (`~/.claude/`) and **Cursor** (`~/.cursor/`). Switch providers in the sidebar — same polished SwiftUI shell, different data roots.

Built to make AI coding **sessions** first-class — browse, search, and understand what your assistant has been up to.

---

## Features

<p align="center">
  <img src="assets/showcase/02-analytics.png" alt="Session Analytics" width="720" />
</p>

<p align="center">
  <img src="assets/showcase/04-conversation.png" alt="Rich Conversation View" width="720" />
</p>

- **Claude Code ↔ Cursor Switch** — Segmented control in the sidebar; sessions, analytics, history, and config follow the active provider
- **Session Analytics** — Token consumption, cost breakdowns, model distribution, and session trends
- **Session History Browser** — Sessions grouped by project with timestamps, model info, and token counts
- **Rich Conversation View** — Full timeline with markdown rendering, syntax highlighting, and collapsible tool blocks (Cursor `<user_query>` shown as normal user messages)
- **Tool Block Display** — Every tool invocation rendered with name, icon, file path, and result
- **Extended Thinking** — Collapsible thinking blocks with distinct purple accent
- **Fuzzy Search (&#x2318;K)** — Spotlight-style search across sessions, commands, file paths, and more
- **Slash Commands** — Browse `~/.claude/commands/` plus plugin commands
- **Skills** — Claude: `~/.claude/skills/` + plugins; Cursor: `~/.cursor/skills-cursor/` + `~/.claude/skills/`
- **MCP Servers** — Live connection status indicators with color-coded SF Symbols
- **Models** — Browse available models and their capabilities
- **Sub-agents** — Create, edit, and manage custom sub-agents with tools, model, memory, and system prompt
- **Plugins** — View installed plugins and their metadata
- **Output Styles** — Preview output formatting styles (Claude Code)
- **Hooks** — Event hooks grouped by type with matcher patterns and handler details (Claude Code)
- **Session TODOs** — Per-session todo lists with status tracking (Claude Code)
- **Plans** — Browse `~/.claude/plans/` with rendered markdown and file watching
- **Debug Log Viewer** — Color-coded log levels, search, filtering, and paginated loading
- **Prompt History** — Browse input history with date grouping and project filtering
- **AI Session Summaries** — Goal, outcome, helpfulness, and friction indicators from facets
- **Memory** — Per-project auto-memory files with rendered markdown and live watching
- **Menu Bar** — Quick recent sessions and stats that follow the active provider

> **See all features with screenshots in the [Feature Showcase](SHOWCASE.md).**

---

## Capabilities

| Category | Feature | Description |
|----------|---------|-------------|
| **Providers** | Claude Code / Cursor Switch | Persistable sidebar switch; loaders and navigation adapt per provider |
| **Analytics** | Session Analytics Dashboard | Claude `stats-cache.json` or Cursor aggregates from transcripts |
| **Sessions** | Dual Transcript Parsers | Claude: `~/.claude/projects/`; Cursor: `~/.cursor/projects/*/agent-transcripts/` |
| | Session History Browser | Sessions grouped by project with timestamps, model, token counts |
| | Real-time File Watching | Auto-updates via GCD dispatch sources with 1s debounce |
| | Per-Project Configuration | Supports global (`~/.claude/`) and per-project (`.claude/`) scopes |
| | Session Detail View | Full conversation timeline with collapsible blocks and scroll-to-bottom |
| **Conversation** | Markdown Rendering | Rich text with syntax highlighting via MarkdownUI + HighlightSwift |
| | Code Diff Viewer | Syntax-highlighted inline diffs for Edit tool blocks |
| | Bash Output Renderer | Terminal command output with monospace styling and exit status |
| | Extended Thinking | Collapsible thinking blocks with distinct purple accent |
| | Tool Blocks | Every tool invocation rendered with name, icon, file path, and result |
| | In-Session Search | &#x2318;F to search within the current conversation |
| **Diagnostics** | Debug Log Viewer | Parse and browse `~/.claude/debug/` logs with color-coded levels, search, filtering, and paginated lazy loading |
| | Auto-scroll to Error | Opens directly at the first error entry for quick triage |
| | Relative Timestamps | Toggle between absolute (HH:mm:ss.SSS) and relative (+offset) time display |
| **History** | Prompt History Browser | Claude history.jsonl or Cursor chat prompt history |
| **AI Summaries** | Session Facets | AI-generated analysis (goal, outcome, helpfulness) from `~/.claude/usage-data/facets/` |
| | Outcome & Helpfulness Badges | Color-coded badges for success/partial/failure and helpfulness rating |
| | Goal Categories | Tag chips showing categorized session goals with counts |
| | Friction Indicators | Subtle indicators for tool failures, misunderstandings, and other friction |
| | Live File Watching | Auto-updates when new facets appear via GCD dispatch sources |
| **Search** | Universal Search (&#x2318;K) | Fuzzy search across sessions, AI summaries, history, commands, skills, memory, MCP servers, plugins, output styles, models, sub-agents, plans, TODOs, and debug logs |
| | Grouped Results | Results organized by category with counts |
| | Quick Access | Empty state shows shortcuts, counts, and recent sessions |
| **Configuration** | Commands / Skills / MCP / Models / Sub-agents / Plugins | Browse Claude and Cursor config surfaces (plugin skills/commands included for Claude) |
| | Output Styles / Hooks / TODOs / Plans / Memory | Claude Code–specific config browsers |
| | Scope Badges | Global, Project, and Plugin scopes |
| **Integrations** | IDE/Editor | One-click open files in VS Code, Cursor, Xcode, or Zed |
| | Terminal Selection | Pick your terminal: Terminal, iTerm2, Warp, Ghostty, Kitty, Alacritty |
| | Quick Command Re-run | Click any Bash command to copy or open in your terminal |
| | Resume Clipboard | Copy `claude --resume` / `agent --resume` for the selected session |
| **Export** | Session Export | Export sessions as Markdown or PDF with configurable options |
| | Copy Markdown | One-click copy of session content as Markdown to clipboard |
| | Share Sheet | Native macOS share sheet integration for exported files |
| **Navigation** | Font Scaling | ⌘+ / ⌘- / ⌘0 to zoom the entire UI |
| | Keyboard Shortcuts | Full keyboard navigation with discoverable shortcut hints |
| | Help Book (⌘?) | Keyboard reference, feature overview, and getting started guide |
| **App** | Onboarding Flow | First-run welcome with CLI detection, session discovery, and feature tour |
| | Homebrew Distribution | `brew install --cask DoAutumn/tap/claude-session` |
| **Design** | Dark Theme | Warm golden accent (`#E8A642`) on near-black backgrounds |
| | SF Symbols | All icons are SF Symbols with bounce, pulse, and replace animations |
| | Design Tokens | Centralized `SessionTheme` for colors, spacing, radii, and typography |
| **Architecture** | Swift 6 | Strict concurrency with `@MainActor` default isolation |
| | Observation | `@Observable` with `@State` — no `ObservableObject` |
| | Protocol-Driven DI | Services injected via SwiftUI `EnvironmentValues` |
| | Provider System | Extensible `ProviderDescribing` protocol (Claude Code + Cursor) |
| | Swift Testing | `@Test`, `#expect`, `#require` with hand-written mocks |

---

## Getting Started

### Install with Homebrew

```bash
brew install --cask DoAutumn/tap/claude-session
```

> Note: Homebrew core already has a cask named `session` (the Session messenger). Use the fully-qualified tap name above.

### Prerequisites

| Tool | Version | Install |
|------|---------|---------|
| macOS | 14.0+ | — |
| Xcode | 16.0+ | Mac App Store |

Install SwiftLint and SwiftFormat via Homebrew: `brew install swiftlint swiftformat`.

### Build & Run

```bash
git clone https://github.com/DoAutumn/session.git
cd session
brew install swiftlint swiftformat
open Session.xcodeproj
```

Hit **&#x2318;R** in Xcode and you're up. Or build from the command line:

```bash
xcodebuild -scheme Session -destination 'platform=macOS' -skipMacroValidation build
```

### Run Tests

```bash
xcodebuild test -scheme Session -destination 'platform=macOS' -skipMacroValidation
```

Tests use [Swift Testing](https://developer.apple.com/documentation/testing/) (`@Test`, `#expect`, `#require`) — not XCTest.

---

## Architecture

```
Session/Sources/
├── App/           # Entry point, ContentView, AppState, Settings
├── Models/        # Value-type structs — Project, Session, Message, ContentBlock, ProviderKind
├── Protocols/     # Service protocols (SessionLoading, ProviderDescribing)
├── Services/      # Concrete implementations + SwiftUI Environment DI
│   └── Providers/ # ClaudeCodeProvider, CursorProvider
├── Theme/         # Design tokens (SessionTheme) + Markdown theme
├── Utilities/     # Parsers, terminal launcher
└── Views/         # SwiftUI views organized by feature
    ├── Analytics/     # Dashboard + charts
    ├── Components/    # Sidebar, StatusBar, Shimmer
    ├── Config/        # Skills, commands, MCP, plugins, …
    ├── History/       # Prompt history browser
    ├── Memory/        # Memory file browser
    ├── MenuBar/       # Menu bar popover
    ├── Project/       # Project sessions list
    ├── Plans/         # Plans browser
    ├── Search/        # &#x2318;K overlay
    ├── Session/       # Conversation detail, tool blocks, thinking
    └── Todos/         # Per-session todo overview
```

### Tech Stack

| Layer | Choice |
|-------|--------|
| Language | Swift 6 with strict concurrency |
| UI | SwiftUI + Observation (`@Observable`) |
| Concurrency | `MainActor` default isolation |
| DI | Protocol-driven services via `EnvironmentValues` |
| Markdown | [MarkdownUI](https://github.com/gonzalezreal/swift-markdown-ui) |
| Syntax Highlighting | [HighlightSwift](https://github.com/appstefan/HighlightSwift) |
| Linting | SwiftLint (strict profile) |
| Formatting | SwiftFormat |
| Testing | Swift Testing with hand-written mocks |

### Design System

Session uses a custom dark theme built around a warm golden accent (`#E8A642`) on near-black backgrounds (`#0D0D0F`). All icons are **SF Symbols** with symbol effects (bounce, pulse, replace transitions). Typography scales dynamically with user preference (&#x2318;+/&#x2318;-).

Design tokens live in [`SessionTheme.swift`](Session/Sources/Theme/SessionTheme.swift) — colors, spacing, radii, and typography all in one place.

### How It Works

```
~/.claude/projects/   or   ~/.cursor/projects/
        │                         │
        ▼                         ▼
┌─────────────────┐     ┌────────────────────┐
│  SessionLoader   │     │ CursorSessionLoader │
└────────┬────────┘     └─────────┬──────────┘
         └────────────┬───────────┘
                      ▼
              ┌───────────────┐
              │   AppState     │  providerKind switch
              └───────┬───────┘
                      ▼
              ┌───────────────┐
              │  SwiftUI Views │
              └───────────────┘
```

---

## Contributing

We welcome contributions of all sizes — bug fixes, new features, documentation, or just fixing a typo.

### Quick Start

1. Fork the repo
2. Create a feature branch from `main`
3. Make your changes with tests
4. Ensure the build passes with zero warnings
5. Ensure all tests pass
6. Ensure SwiftLint passes
7. Open a PR against `main`

See [CONTRIBUTING.md](CONTRIBUTING.md) for the full guide on code style, architecture conventions, and testing expectations.

### Code Style at a Glance

- **Swift 6** — All types are implicitly `@MainActor` (no manual annotations needed)
- **`@Observable`** with `@State` — not `ObservableObject`
- **SF Symbols only** — No custom icon assets
- **Swift Testing** — `@Test`, `#expect`, `#require` for all new tests
- **Hand-written mocks** — In `SessionTests/Mocks/`, no mocking frameworks

---

## Roadmap

Session is early. There's a lot to build and we'd love your help. Track what's planned and in progress on the [issues page](../../issues).

---

## Community

- **Found a bug?** [Open an issue](../../issues)
- **Have an idea?** [Start a discussion](../../discussions)
- **Want to contribute?** [Read the guide](CONTRIBUTING.md) and send a PR

---

## Acknowledgments

- Built with [Claude Code](https://claude.ai/code) and [Cursor](https://cursor.com)
- [MarkdownUI](https://github.com/gonzalezreal/swift-markdown-ui) for rich text rendering
- [HighlightSwift](https://github.com/appstefan/HighlightSwift) for code syntax highlighting
- Every SF Symbol that made the UI feel native

---

## License

MIT — see [LICENSE](LICENSE) for details.

No tracking. No analytics. Analyze the code yourself, or ask your Claude to do it. :)

Made with coffee, Claude Code, and Cursor.

<p align="center">
  <sub>If you find Session useful, consider giving it a star. It helps others discover the project.</sub>
</p>
