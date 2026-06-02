# ScholarKit

ScholarKit is an open-source iOS research workspace for social science graduate students.

It brings together the daily pieces of graduate research: papers, primary sources, scanned books, notes, voice memos, timelines, people, citations, tasks, and AI-assisted document workflows. The goal is to make reproducible AI research practices more accessible to non-CS researchers in fields such as international relations, political economy, public policy, history, and area studies.

![ScholarKit UI preview](docs/screenshots/scholarkit-ui-redesign.png)

## Why This Exists

Social science researchers increasingly use AI for reading, note-taking, translation, summarization, and document triage, but much of that work happens in private, fragile, non-reproducible chat workflows. ScholarKit treats AI as part of a research pipeline instead:

- Archive papers, images, books, OCR output, and source metadata in one local workspace.
- Connect notes, voice memos, tasks, timelines, people, and citations.
- Use AI for focused research operations such as OCR cleanup, file renaming, citation extraction, timeline extraction, and policy-document summarization.
- Keep the workflow understandable enough for researchers who are not professional software engineers.

The project is early-stage, but it is built from an actual graduate research workflow and is intended to become a maintained open-source toolkit for social science research.

## Features

- **Archive**: register PDFs, images, primary sources, datasets, newspapers, books, and notes with author/year/tag metadata.
- **PDF and OCR workflow**: import files, preview PDFs, scan books or handouts, and save OCR output.
- **Research projects and tasks**: track thesis, article, coursework, job-search, and exam work.
- **Memo and voice notes**: write text notes, record voice memos, and transcribe audio.
- **Bookshelf**: manage books and extract book lists from shelf photos.
- **Timeline and people**: structure historical events, actors, and relationships for qualitative research.
- **Citation utilities**: generate bibliography entries in APA, JST, MLA, and Chicago-like formats.
- **AI support**: direct OpenAI and Claude service wrappers with local Keychain-based API key storage.
- **Local-first storage**: SwiftData models and local document storage by default.

## Screenshots

The current public screenshot is generated from the UI redesign document:

- [UI redesign preview](docs/screenshots/scholarkit-ui-redesign.png)

More simulator screenshots will be added as the iOS UI stabilizes.

## Tech Stack

- iOS 17+
- SwiftUI
- SwiftData
- PDFKit
- Vision
- AVFoundation
- Speech framework
- EventKit
- OpenAI API and Claude API service wrappers

## Repository Structure

```text
ScholarKit/
  ScholarKit/              iOS app source
    App/                   app entry and root navigation
    Features/              archive, tasks, memo, camera, voice, bookshelf, timeline
    Models/                SwiftData models
    Services/              AI, OCR, speech, camera, file, keychain, citation services
    Resources/             app resources and Info.plist
  Design/                  product and UI design notes
  docs/screenshots/        public README screenshots
  REQUIREMENTS.md          implementation requirements and sprint plan
  ROADMAP.md               public development roadmap
```

## Getting Started

Requirements:

- macOS with Xcode 15 or newer
- iOS 17 simulator or device

Open the project:

```bash
open ScholarKit.xcodeproj
```

Build and run the `ScholarKit` scheme in Xcode.

Optional AI features require the user to provide their own API key inside the app settings. API keys are stored locally in Keychain.

## Current Status

ScholarKit is a v0.1.0 early public release. Core data models and many research-workflow screens are implemented. The next milestones focus on reliability, public onboarding, reproducible research logs, timeline extraction, global search, and polished import/export flows.

See [ROADMAP.md](ROADMAP.md) for planned work.

## Open Source Goals

ScholarKit is intended to serve an underserved ecosystem: social science researchers who want practical AI-assisted research workflows without turning their scholarship into opaque one-off chat sessions. The project aims to make these workflows inspectable, reusable, teachable, and easier to adapt across institutions and languages.

## Contributing

Contributions are welcome, especially from graduate students, librarians, research assistants, public-policy researchers, and developers interested in research infrastructure. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT License. See [LICENSE](LICENSE).
