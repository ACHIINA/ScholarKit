# Contributing to ScholarKit

ScholarKit is an early-stage research tool. Contributions should keep the app useful for social science graduate students and understandable for contributors who may not be full-time software engineers.

## Useful Contributions

- Bug reports with screenshots, device information, and reproduction steps.
- Small fixes to SwiftUI screens, SwiftData models, import/export flows, and documentation.
- Research-workflow ideas from social science fields such as political science, international relations, public policy, history, sociology, economics, and area studies.
- Accessibility, localization, and onboarding improvements.
- Tests or fixtures for citation formatting, OCR cleanup, timeline extraction, and metadata extraction.

## Development Setup

1. Install Xcode 15 or newer.
2. Open `ScholarKit.xcodeproj`.
3. Build the `ScholarKit` scheme for an iOS 17 simulator or device.

Optional AI features require user-provided API keys. Do not commit real API keys, personal research data, private PDFs, or student records.

## Pull Request Guidelines

- Keep changes focused and explain the research workflow they improve.
- Prefer local-first behavior and explicit user control.
- Avoid adding remote services unless they are optional and clearly documented.
- Keep AI outputs inspectable and editable by the researcher.
- Update `README.md`, `REQUIREMENTS.md`, or `ROADMAP.md` when changing user-facing behavior.

## Privacy Rule

ScholarKit handles research notes, source files, OCR text, voice transcripts, and potentially sensitive academic work. Treat privacy as a core requirement. New features should avoid uploading user data unless the user explicitly initiates an AI action and understands what will be sent.
