# Security Policy

## Reporting a Vulnerability

Please do **not** post real business/customer data, signing keys, or exploitable vulnerabilities in public Issues or Pull Requests.

If you discover a security or privacy issue in **KoraBill (`hisabflow`)**:

1. Open a private security advisory via this repository's **Security** tab (**Report a vulnerability**), if enabled.
2. Otherwise, open a minimal issue asking the maintainer for a private contact channel without sharing exploit details publicly.

## Security Notes

- KoraBill is designed as a 100% offline app with no `INTERNET` permission. See [PRIVACY_POLICY.md](PRIVACY_POLICY.md).
- Android release signing reads `android/key.properties` if present (excluded via `.gitignore`); never commit `key.properties`, `*.jks`, or `*.keystore` files.
- When opening issues or PRs, use dummy test data only.
