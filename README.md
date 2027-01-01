# KoraBill (HisabFlow) — 100% Offline GST Billing & Accounting

[![Flutter CI](https://github.com/marothiaabhi/hisabflow/actions/workflows/flutter-ci.yml/badge.svg)](https://github.com/marothiaabhi/hisabflow/actions/workflows/flutter-ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

**KoraBill** (`com.korabill.app`, repo: `hisabflow`, v`4.1.0+5`) is a **100% offline Flutter Android** GST billing, inventory, and business accounting application.

> **Privacy First:** KoraBill does **not** request the `INTERNET` permission. All invoices, parties, items, expenses, bank ledger entries, and workspace settings stay strictly on-device. See [PRIVACY_POLICY.md](PRIVACY_POLICY.md).

## Key Features & Modules

- **Offline-First GST Billing & Invoicing** — create, manage, preview, print, and share GST invoices & quotations as PDFs (`pdf`, `printing`, `share_plus`).
- **Parties & Optional On-Device Contacts Sync** — import phone contacts locally (`flutter_contacts`) with prominent disclosure; contacts never leave the device.
- **Inventory, Expenses & Bank Ledger** — track items, recurring entries, expenses, cash & bank ledger entries.
- **Charts & QR Codes** — visual analytics (`fl_chart`) and QR generation (`qr_flutter`).
- **Local Backups & Restore** — JSON backup export and Storage Access Framework (SAF) restore (`file_picker`, `path_provider`).
- **Typography** — bundled `PlusJakartaSans` and `NotoSansDevanagari` fonts for crisp English and Hindi rendering.

## Build & Test

Requires Flutter SDK (Dart `^3.14.0`).

```bash
flutter pub get
flutter test
flutter build apk --release
```

## Contributing & Security

Contributions, bug reports, and feature ideas are welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) before opening a Pull Request. All changes to `main` are reviewed and approved by the maintainer before merging.

To report a security or privacy issue responsibly, see [SECURITY.md](SECURITY.md).

## License

Released under the [MIT License](LICENSE).
