# Changelog

All notable changes to Photo Backup are documented here.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and this project uses [Semantic Versioning](https://semver.org/).

## [1.0.0] - 2026-12-06

### Added

- Phone-friendly upload page (pick or drag) served by a PowerShell HTTP server.
- Files stored per month (`yyyy-MM`) from the file date.
- SHA-256 duplicate detection with a `.hashes.json` index.
- Unique-name handling and unsafe file name cleanup.
- Per-month statistics API and UI.
- End-to-end self test (`Test-PhotoBackup.ps1`) and GitHub Actions CI.
