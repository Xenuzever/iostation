# Contributing

Issues and pull requests are welcome. Please write them, commit messages and code comments in English. Parts of the documentation and specs are still in Japanese.

## Before you change behaviour

Specs come first. Propose new behaviour, changes to behaviour, directory layout, CI or signing as an OpenSpec change under `openspec/changes/<change-id>/`, and wait for review before implementing. Typos, comments, refactors and bug fixes that restore specified behaviour need no proposal. [AGENTS.md](AGENTS.md) describes the full process.

## Checks

```bash
release/ios/tests/test.sh                     # needs envsubst, ruby, python3; macOS
shellcheck -S warning -x release/ios/*/*.sh
actionlint
openspec validate --all --strict
```

The tests are offline. Do not run `bootstrap.sh --init`, `setup_secrets.sh`, a writing `fastlane match` or a deployment just to test a change.

## Commits

- One logical change per commit, in [Conventional Commits](https://www.conventionalcommits.org/) form; say why in the body.
- Edit templates, not generated files.
- If an AI agent helped, keep its `Co-Authored-By` line.
