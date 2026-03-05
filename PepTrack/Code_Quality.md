# PepTrack Code Quality 

## Scope

This workflow covers 3 steps:
1. Style guide checks
2. Dead code checks
3. Duplicate code checks

Run all commands from the repository root (`PepTrack`).

---

## 1) Style Guide Checks

### Recommended tools

### One-time setup (macOS)
```bash
brew install swiftlint swiftformat
```

### Run style checks
```bash
swiftlint lint --strict
swiftformat . --lint --swift-version 5.10
```

### Auto-fix formatting (safe first pass)
```bash
swiftformat . --swift-version 5.10
```

### If strict lint fails with many errors
Use a phased rollout instead of trying to fix everything in one PR:

```bash
swiftlint lint > swiftlint.txt
swiftformat . --lint --swift-version 5.10 > swiftformat.txt
```

---

## 2) Dead Code Checks

### Tool
- **Periphery** 

### Install (if needed)
```bash
brew install peripheryapp/periphery/periphery
```

### Run scan
```bash
periphery scan --project PepTrack.xcodeproj --schemes PepTrack -- -destination "platform=iOS Simulator,name=iPhone 17"
```

### Save report to file
```bash
periphery scan --project PepTrack.xcodeproj --schemes PepTrack -- -destination "platform=iOS Simulator,name=iPhone 17" > periphery.txt
```

---

## 3) Duplicate Code Checks

### Tool
- **jscpd** (language-agnostic clone detector)

### Run without install (recommended)
```bash
npx jscpd PepTrack --pattern "**/*.swift" --reporters console,markdown --output .jscpd-report
```

- Optional strict mode example:
```bash
npx jscpd PepTrack --pattern "**/*.swift" --min-lines 10 --min-tokens 70 --threshold 2
```

---

## Suggested Team Routine

1. Create/update feature code.
2. Run style checks and format.
3. Run Periphery and clean true dead code.
4. Run duplicate scan and refactor obvious clones.
5. Commit with clear message, then open PR with findings summary.
