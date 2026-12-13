# AGENTS.md

Ichido is an on-device speaking and pronunciation practice app for iPhone, built natively in SwiftUI. English launches first; more languages follow, so keep language-specific code behind clear boundaries. No audio or user data leaves the device.

## Before you work
1. Read `docs/product/brief.md` (what we are building and why).
2. Read `docs/decisions.md` (what is already decided). Do not reopen a decision without a new reason.
3. Check `docs/open-questions.md` if your task touches one of them.

## While you work
- Add every decision you make to `docs/decisions.md`: date, decision, and a one-line why. Newest at the bottom.
- When you answer an open question, move it from `docs/open-questions.md` into the decision log.
- Keep the app lean: every feature earns its place.
- Tests only where they guard real behaviour (data, storage, migrations, scoring). No tests for UI text or trivial views.
- Size work in steps or PRs, never in human days or weeks.
- The owner's English isn't native: write plainly and explain wording choices.
