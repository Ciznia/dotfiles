---
name: review-pr
description: Review a pull or merge request together with the owner, interactively, one small block at a time; they annotate issues, we discuss each, and it ends with the full list of issues.
argument-hint: <owner> <repo> <pr-number> [forge]
disable-model-invocation: true
---

# Review a PR together

Arguments: `$ARGUMENTS`

## 1. Resolve the target

The arguments are positional: `owner repo number [forge]`.

- `owner`: user, org or group. On GitLab it can be a nested group path
  (`group/subgroup`).
- `repo`: the repository (project) name.
- `number`: the PR number (GitHub) or MR iid (GitLab); strip a leading `#` or `!`.
- `forge` (optional, default `github`): an alias, a host, or a URL.

| forge alias      | base URL                                  | kind   |
| ---------------- | ----------------------------------------- | ------ |
| `github` (default) | `https://github.com`                    | GitHub |
| `gitlab`         | `https://gitlab.com`                      | GitLab |
| `koln`           | `https://git.archi-lab.io/students/ddd/ws26` | GitLab |

Anything else is taken as a host (`gitlab.example.org`) or a URL; add
`https://` when no scheme is given. A forge URL may carry a path: that path is
a group prefix put in front of `owner`. So `koln` with owner `team-a` means
the project `students/ddd/ws26/team-a/<repo>` on `git.archi-lab.io`. A host
containing `github` is GitHub; otherwise assume GitLab, and say so if that
guess is what decided it.

If an argument is missing or the number isn't a number, ask for it rather than
guessing. Say the resolved URL in one line before fetching.

## 2. Fetch the PR

Read the title, description, author, base and head branches, the list of
changed files and the full diff. Also read existing review comments, so we
don't raise what is already being discussed.

- GitHub: `gh pr view <n> --repo <owner>/<repo> --json title,body,author,baseRefName,headRefName,files,comments,reviews`
  and `gh pr diff <n> --repo <owner>/<repo>`; for a GitHub Enterprise host,
  set `GH_HOST`.
- GitLab: `glab mr view <n> --repo <full/project/path> --comments` and
  `glab mr diff <n> --repo <full/project/path>`, with `GITLAB_HOST=<host>` for
  a host other than gitlab.com. If `glab` is missing or not logged in to that
  host, fall back to the REST API with `curl` (project path URL-encoded:
  `/api/v4/projects/<encoded>/merge_requests/<n>` and `.../changes`), sending
  `PRIVATE-TOKEN` from `$GITLAB_TOKEN` if set.

When a block can't be understood from the diff alone, read the surrounding
file at the head commit (`gh api` / the GitLab files API, or a local clone if
the repo is checked out), instead of guessing.

If the tools are missing or unauthenticated, say exactly what is needed (in
Nushell syntax for any command the owner runs) and stop.

## 3. Orient

Give a short overview: what the PR is meant to do (from its description and
the diff), how big it is, and the order we will walk it in. Order the files so
the reader meets definitions before their uses (types, schemas and docs
first, then logic, then tests and generated or lock files last). Offer to
skip generated, vendored or lock files.

## 4. Walk it block by block

A block is a small, coherent piece: one hunk, or a few adjacent hunks or
paragraphs that only make sense together, usually 5 to 40 lines. Split a big
hunk at logical boundaries. Never show more than one block per message.

For each block:

1. Header: `Block <i>/<total> · <file>:<start>-<end>`.
2. The diff of that block, in a fenced `diff` block (or the prose, for
   Markdown/ADR changes).
3. One or two sentences on what it does, in plain words.
4. Anything you notice yourself (bugs, unclear wording, inconsistency with an
   earlier block, missing case), kept brief and marked as yours. Don't bury
   the owner's turn under a wall of findings.
5. Stop and wait. The owner either annotates an issue, asks a question, or
   moves on (`next`, `ok`, `lgtm`, empty-ish replies).

When the owner annotates an issue, discuss it: check it against the code,
agree, push back with a reason if it looks wrong, or sharpen it. Once settled,
record it and confirm in one line: `Noted #<k>: <summary>`. Issues you raised
yourself only go on the list when the owner agrees to keep them.

The owner can also say `back`, `skip <file>`, `jump to <file>`, `list`
(show the issues so far), `drop #<k>`, `edit #<k> ...` or `done` (stop early
and go to the summary). Accept these in plain words too.

## 5. Keep the list

For each issue, keep:

- `#k` number, in the order recorded
- location: `file:line` (head side of the diff)
- severity: `blocker`, `major`, `minor` or `nit` (propose one, the owner can
  change it)
- the issue, in the owner's terms, one or two sentences
- a suggested fix when one came out of the discussion

## 6. Summary

When every block is seen (or on `done`), give the full list grouped by
severity, blockers first, each as
`#k · file:line · issue — suggested fix`, then a one-line overall verdict
(approve, approve with nits, request changes) that the owner can override.

Then ask what to do with it. Offer: posting it as review comments on the
PR/MR, or saving it as a Markdown file. Never post, approve or request
changes on the forge without the owner's explicit go-ahead for that exact
content, and show what will be posted first.
