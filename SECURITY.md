# Reporting vulnerabilities

MacBridge is a personal-use preview. Security fixes target the current `main` branch; there is no separate maintenance or response-time commitment for older versions.

Do not put vulnerability details, private keys or screen content in a public issue. If **Security → Advisories → Report a vulnerability** is available, use that private channel. Otherwise, open an issue asking for a private contact without disclosing sensitive details.

Include the affected commit/version, platform, the attacker's initial access, expected behavior and a small local reproducer. Use synthetic content and temporary identities instead of real user data. Do not test other people's devices or shared networks without permission.

## Scope and limits

Virtual display privacy, pairing approval, persistent identities, TLS validation, message boundaries and resource lifetime are priorities. The local network is not assumed trustworthy. A compromised operating system or someone physically viewing the display is outside the protection this app can provide.

See [docs/security.md](docs/security.md) for the design and known limits. A review without findings is not a security guarantee. Private CGVirtualDisplay APIs, the third-party initial-pairing component and platform media drivers require continued compatibility and maintenance work.
