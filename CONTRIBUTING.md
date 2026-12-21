# Contributing to Pippin

Thank you for your interest in contributing to **Pippin**!

## Development Setup

### Requirements
- **macOS 15.0 (Sequoia)** or later
- **Xcode 16+**
- Optional: [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`) if you add, remove, or rename Swift source files

### Building Locally
```bash
git clone https://github.com/ctudoudou/Pippin.git
cd Pippin

# If you added or moved source files, regenerate Pippin.xcodeproj:
xcodegen generate

# Build from the command line:
xcodebuild -project Pippin.xcodeproj -scheme Pippin -configuration Debug build
```

Or open `Pippin.xcodeproj` in Xcode and press `⌘R`.

> **Tip for local development signing:** To avoid macOS resetting Screen Recording permission after every rebuild, select your personal Apple Development team in Xcode's **Signing & Capabilities** (please do not commit your personal `DEVELOPMENT_TEAM` to `project.yml`).

## Adding or Improving Translations

All in-app UI strings live in [`Pippin/Services/L10n.swift`](Pippin/Services/L10n.swift):
1. Add a new case to `AppLanguage` (with its BCP-47 code and native display name).
2. Add its matching language prefix in `AppLanguage.resolvedCode`.
3. Implement a translation function covering every case of `L10nKey` (the Swift compiler will verify exhaustiveness).

## Submitting a Pull Request

1. Fork the repository and create a descriptive feature or fix branch.
2. Keep commits clean and focused (e.g. `feat: ...`, `fix: ...`, `docs: ...`).
3. Ensure `xcodebuild -project Pippin.xcodeproj -scheme Pippin -configuration Release build` succeeds with zero errors.
4. Open a Pull Request describing what changed and why (screenshots or short recordings are appreciated for UI changes).
