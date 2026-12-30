# Security Policy

## Reporting a vulnerability

Please do not put details of a vulnerability in a public issue.

If the repository's **Security** tab offers **Report a vulnerability**, use it. Otherwise, open an issue that only asks for a private contact.

There are no releases yet, so fixes are made on `main`.

## Scope

iostation handles signing material: App Store Connect API keys, the match passphrase, SSH deploy keys and GitHub Secrets. Reports about exposure of any of these are especially welcome.

## If you provisioned secrets with an earlier version

Earlier versions of `setup_secrets.sh` and `bootstrap.ps1` stored a literal `-` instead of several secret values. Run `bootstrap.sh --init --force-secrets`.

## Handling your own secrets

- Never commit `.env.platform`, `.env.local`, `*.p8`, `*.p12` or private keys.
- Keep the signing repository private.
- Certificates are never revoked automatically; see the [signing policy](release/ios/policies/signing-policy.md).
