# Contributing to KoraBill (HisabFlow)

Thank you for your interest in contributing to **KoraBill** (`marothiaabhi/hisabflow`)! Everyone is welcome to view the code, open issues, comment, and propose edits or improvements through **Pull Requests**.

> All changes to `main` are reviewed and approved by the repository maintainer before merging.

## How to Propose Changes

1. **Fork** this repository to your GitHub account.
2. **Create a branch** from `main`:
   ```bash
   git checkout -b feat/your-change-name
   ```
3. **Keep the app 100% offline**: do not introduce `INTERNET` permissions, analytics SDKs, or cloud uploads without maintainer approval.
4. **Run checks locally**:
   ```bash
   flutter pub get
   flutter analyze
   flutter test
   ```
5. **Never commit secrets or real business data**: do not include `android/key.properties`, `*.jks`, `*.keystore`, real GSTINs, real customer phone numbers, or invoices.
6. **Commit and push** to your fork, then open a **Pull Request** against `main` using the PR template.
