# Design principles

Why iostation is built the way it is.

1. **Specs before code.** OpenSpec (`docs/openspec/`) says what the system does; code follows it.
2. **One source of truth.** Settings live in `.env` files; Xcode and fastlane files are generated from templates. Fix the template, not the output.
3. **Idempotent.** Running a command again checks what exists and does not duplicate or overwrite it unless asked (`--force-secrets`).
4. **Fail fast.** A missing value or tool stops the run with a message. Errors are not hidden.
5. **Interaction only at init.** The `--init` wizard may ask questions and saves the answers. Everything else runs unattended.
6. **Certificates are precious.** Nothing revokes, deletes or rotates them automatically.
7. **Product and release stay apart.** `release/` reaches `apps/` only through settings and paths, never by importing code.
8. **Scripts do the work.** Workflows are meant to be thin callers. The current workflows still contain logic that belongs in scripts.
9. **No lock-in.** Output is ordinary Xcode, fastlane and GitHub Actions files in repositories you own.

## Architecture scope

A layered domain-driven architecture and class-level SOLID rules are not applied: the project is a few hundred lines of shell, Ruby configuration and templates with no domain model. The parts that carry over are applied: one direction of dependency (workflows → scripts → templates and settings), one job per script, and shared helpers in one place.
