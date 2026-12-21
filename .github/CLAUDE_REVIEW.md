# Claude and Grok Bot PR review

Claude Code reviews pull requests in this repository. Grok Bot can then evaluate that critique. The workflow is `.github/workflows/claude-review.yml`.

## What runs

- A non-draft pull request is reviewed when it is opened, updated, or marked ready for review.
- Claude also replies when `@claude` appears in a pull request comment, an inline review comment, or a submitted review.
- Draft pull requests are not auto-reviewed. `@claude` still works on a draft if someone asks.

## Setup

1. Install the [Claude GitHub App](https://github.com/apps/claude) on `jakemparker/elite-ballistics`.
2. Add **one** repository Actions secret:
   - `CLAUDE_CODE_OAUTH_TOKEN` — Claude Pro/Max subscription token from `claude setup-token`
   - `ANTHROPIC_API_KEY` — Anthropic API key

   If both secrets are set, the workflow passes both and Claude Code uses the API key. If neither is set, the job skips with a notice and does not fail the pull request.

The workflow needs these `GITHUB_TOKEN` permissions: `contents: read` on auto-review (`contents: write` only for `@claude` mentions, so an explicit fix request can push), `pull-requests: write`, `issues: write`, `id-token: write`, and `actions: read`.

The Claude GitHub App install grants the app's own permission set, including Contents, Issues, Pull requests, and Actions. Auto-review itself does not push commits.

## Two-bot protocol

1. Claude posts one review and ends with `Verdict: Approve`, `Verdict: Request Changes`, or `Verdict: Comment`.
2. Grok Bot may reply with a technical evaluation. Grok Bot comments on GitHub as `cursor[bot]`. Include `@claude` only when Claude should answer.
3. Claude may answer that evaluation once.

**Stopping rule:** at most **two** automated critique rounds per pull request unless Jake intervenes. A human `@claude` comment always gets a reply and starts a new window. After two Claude verdicts since the last human comment or review, further `@claude` mentions from `cursor[bot]` are skipped.

Claude must not `@`-mention Grok Bot or any other bot. Auto-review never pushes commits. `@claude` pushes only when the comment explicitly asks to implement, fix, or commit.

## Loop guards

- Comments and reviews from `claude[bot]` and `github-actions[bot]` never start a run.
- Other bots are ignored, except `cursor[bot]`, which is the Grok Bot identity.
- The Claude Code action also rejects bot authors unless they are listed in `allowed_bots`.
