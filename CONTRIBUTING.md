# Contributing to Session

Thanks for your interest in contributing to Session! Here's how to get started.

## Prerequisites

- macOS 15.0+
- Xcode 16.0+

Install SwiftLint and SwiftFormat via Homebrew:

```bash
brew install swiftlint swiftformat
```

## Building

```bash
git clone https://github.com/DoAutumn/session.git
cd Session
brew install swiftlint swiftformat
open Session.xcodeproj
```

Build with **Cmd+B** in Xcode, or from the command line:

```bash
xcodebuild -scheme Session -destination 'platform=macOS' -skipMacroValidation build
```

## Testing

Run the full test suite:

```bash
xcodebuild test -scheme Session -destination 'platform=macOS' -skipMacroValidation
```

Tests use [Swift Testing](https://developer.apple.com/documentation/testing/) (`@Test`, `#expect`, `#require`). We do not use XCTest for new tests.

## Code Style

- **Swift 6** with `MainActor` default isolation — all types are implicitly `@MainActor`
- **SwiftLint** runs automatically during build (see `.swiftlint.yml`)
- **SwiftFormat** for formatting (see `.swiftformat`)
- Use `nonisolated` only for file I/O or heavy computation
- New service protocols get hand-written mocks in `SessionTests/Mocks/`

## Architecture

```
Session/Sources/
├── App/           # App entry point, ContentView, AppState
├── Models/        # Value-type structs (Project, Session, Message)
├── Protocols/     # Service protocols
├── Services/      # Concrete implementations + Environment DI
├── Theme/         # Design tokens (SessionTheme)
└── Views/         # SwiftUI views organized by feature
```

- **Models** — Plain structs, `Sendable` by default
- **Services** — Protocol-first with `EnvironmentValues` injection
- **State** — `@Observable` with `@State` (not `ObservableObject`)
- **Icons** — SF Symbols only, with symbol effects for stateful icons

## Pull Requests

1. Fork the repo and create a feature branch from `main`
2. Make your changes with tests
3. Ensure build passes with zero warnings
4. Ensure all tests pass
5. Ensure SwiftLint passes
6. Open a PR against `main`
