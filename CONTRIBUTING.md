# Contributing to Azeroth Threatwarden

Thank you for your interest! This guide explains how to report problems, propose ideas and change the project.
Everyone taking part follows the [Code of Conduct](CODE_OF_CONDUCT.md).

**In short:** open an issue with the right form, keep a change small, never show a guess as a fact, call the game only
through Compat (`Core/Compat.lua` and `Core/Compat/`), add tests, update `CHANGELOG.md` and the docs in the same pull request, and run the checks
below before you push.

## Language

Issues, pull requests, commit messages, code comments and public documentation are in **English**. The internal
specification in `docs/specs/` is in Italian; the user manual in `docs/wiki/` is in English only
([ADR 0028](docs/adr/0028-the-wiki-is-in-english-only.md), amending ADR 0009).

## Contents

1. [Before you start](#1-before-you-start)
2. [Reporting a problem or proposing an idea](#2-reporting-a-problem-or-proposing-an-idea)
3. [Changing the code](#3-changing-the-code)
4. [Checks and tests](#4-checks-and-tests)
5. [Git, issues and pull requests](#5-git-issues-and-pull-requests)
6. [What is not accepted](#6-what-is-not-accepted)
7. [Licensing of contributions](#licensing-of-contributions)

## 1. Before you start

- Read the [specification](docs/specs/README.md) and the [ADRs](docs/adr/README.md): they explain what the addon does
  and why. The binding rule is [ADR 0003](docs/adr/0003-data-reliability-categories.md): never show a guess as a fact.
- The addon targets **WoW Forever, Interface 16001**. Check every API in the Forever API dump
  ([ADR 0002](docs/adr/0002-wow-forever-target-and-api-dump.md)) and guard it with the Compat layer.

## 2. Reporting a problem or proposing an idea

- **Bugs**: open an issue with the *Bug report* form and paste the `/atw debug` report.
- **Ideas and questions**: start a topic in the
  [Feedback discussions](https://github.com/Finland6738/azeroth-threatwarden/discussions/categories/feedback); a concrete
  request can become a *Feature request* issue.
- **Checks in the real client**: use the *In-game test report* form.
- **Privacy**: never paste other players' names, whispers, account names or folder paths from your PC.

## 3. Changing the code

- The addon lives in `AzerothThreatwarden/` (Lua 5.1 only, from M1.2): `Core/` infrastructure, `Data/` logic without
  graphics, `UI/` views, `Locales/` texts. Modules talk through the internal event bus.
- Every game API call goes through Compat (`Core/Compat.lua` and the files of `Core/Compat/`); a secret value is never read.
- Every visible string goes through the addon's language table (`L["KEY"]`, `Core/Locale.lua`) and exists in `enUS`
  and `itIT`. The architecture is described in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).
- **Translations**: a new language is one file in `Locales/` and one line in the TOC, and may be partial; follow the
  wiki page [Translating](docs/wiki/Translating.md).
- Saved data changes need a schema migration ([ADR 0005](docs/adr/0005-embedded-ace3-savedvariables-and-schema-versions.md)).
- Libraries are never committed: they are pinned in `.pkgmeta`.

## 4. Checks and tests

```
python -I -X utf8 tools/kit.py fetch         # the libraries and azeroth-kit, at the tags of .pkgmeta
python -m pip install --user lupa==2.8       # once
python -I -X utf8 tools/check_docs.py
python -X utf8 Tests/run_tests.py            # the quick tests
python -X utf8 Tests/run_tests.py --long     # the quick tests and the long scenarios of Tests/long/
python -X utf8 Tests/run_tests.py locale -v  # only the tests whose "file > group > test" name holds the text
python -X utf8 Tests/run_tests.py --jobs 1   # one process instead of one for each core but one
```

`check_docs.py` checks relative links, the wiki sidebar and wiki links (no `-it` page, no `[[Text|Page]]` inside a table), the ADR index, personal data (emails
and personal paths, and who authored each commit: a GitHub noreply address), LF line endings, the addon TOC and the
package contents. The checks of the documents, of the addon and of the package are those of
[azeroth-kit](https://github.com/Finland6738/azeroth-kit) with this addon's rules added in `tools/`; their exceptions, each
with its reason, are in `kit.toml`. They need the fetched kit, and the check of the addon needs lupa. The offline tests run Lua 5.1 through lupa
on a mock client with scripted fights
([ADR 0010](docs/adr/0010-offline-tests-with-lupa-and-a-mock-client.md)); they fetch the libraries when they are missing.
Run them without `-I` when lupa is installed with `--user`: isolated mode hides it.

- A test file is `Tests/test_<name>.lua` (`describe`, `it`, `before_boot`; each test starts on a fresh client). Long
  scenarios go in `Tests/long/`.
- The client the tests run on is the mock client of `azeroth-kit` (`AzerothThreatwarden/Libs/AzerothKit/Mock`, fetched
  with `python -I -X utf8 tools/kit.py fetch` and never edited here: its facts about the client are in its
  `docs/client-facts.md`), with the parts of the game this addon needs in `Tests/mock/`, one area per file. A file there
  cites the dump entries it follows, and says why where it takes the place of the kit. A new API of the game is added
  there after checking the dump; what the dump does not say (what a function returns in a given case) is marked as an
  assumption. A new widget method belongs in the kit: ask for it there (the list is in `docs/roadmap/M28-the-kit.md`).
- A test asks a widget through its getters, through `Mock.Look(widget)` for what has none, or through the helpers of
  `Tests/mock/20_widgets.lua`; it never reads the fields of the mock.
- `Tests/lib/fight.lua` scripts a pull (who has how much threat when, the tank's death, a mob that vanishes or changes
  GUID).

## 5. Git, issues and pull requests

- One branch per step or fix from an up-to-date `main`: `step/m<N>-<k>-<name>`, `fix/<name>`, `docs/<name>`,
  `chore/<name>`.
- Every pull request updates **in the same PR**: `CHANGELOG.md` ("Unreleased"), the affected docs (specs, ADRs and the
  ADR index, both READMEs) and **the wiki pages in `docs/wiki/` (English only) for any user-visible change**. The
  *Docs rule* check enforces it for changes to the addon ([ADR 0008](docs/adr/0008-automatic-rules-ci-docs-rule-wiki-sync.md));
  `python -I -X utf8 tools/kit.py check-pr-docs` tries it on your branch.
- The wiki is **never edited on GitHub**: it is published from `docs/wiki/` after every merge
  ([ADR 0007](docs/adr/0007-github-wiki-generated-from-docs-wiki.md)).
- A pull request reaches `main` as one squashed commit when the checks above and the *Docs rule* are green on
  the maintainer's computer: no GitHub workflow runs them, so please run them before you open one; the maintainer's steps
  are shipped with `tools/ship_step.py`, where the full suite runs only when the owner asks for it
  ([ADR 0006](docs/adr/0006-git-flow-and-automated-shipping.md)).
- A pull request that fixes an issue says `Closes #N`.

## 6. What is not accepted

- Code that sends anything outside the game, posts in chat automatically, telemetry or external services
  ([ADR 0001](docs/adr/0001-local-only-addon-no-network.md)). The only chat message is the crowd control announcement the
  player turns on ([ADR 0033](docs/adr/0033-one-chat-message-for-each-crowd-control-if-the-player-asks.md)).
- Values presented as certain when they are estimated, predicted or unknown.
- Attempts to read secret values or work around the client's restrictions.
- Files copied from the game client, from Omen or from other addons.
- Personal data in the repository.

## Licensing of contributions

By submitting a contribution you agree that it is released under the project's licence, the
[GNU GPL v3.0](LICENSE), and you certify that you have the right to submit it (Developer Certificate of Origin: sign off
your commits with `git commit -s`).
