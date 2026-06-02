# Security Policy

ScholarKit is local-first and may handle sensitive research data, source files, notes, OCR text, and voice transcripts.

## Reporting a Vulnerability

Please open a private security advisory on GitHub if available, or contact the maintainer through the repository profile. Do not include private API keys, unpublished research material, personal records, or sensitive source documents in public issues.

## Data Handling Principles

- User-provided API keys should be stored locally in Keychain.
- AI features should send only the data needed for the user-requested action.
- Private research data, PDFs, transcripts, and notes should not be committed to the repository.
- New remote integrations should be optional, documented, and explicit.

## Supported Versions

ScholarKit is currently in v0.1.x early public development. Security fixes are prioritized for the main branch.
