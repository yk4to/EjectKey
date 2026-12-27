# Contribution Guide

## Feature requests and bugs

If you find any problems or have an idea for a new feature, please let us know in [Issues](https://github.com/yk4to/EjectKey/issues).

Before posting a new issue, Don't forget to check if the same one already exists.

Any pull requests are also welcome. 

## Localization

Currently, English and Japanese localizations are offered.

If you can help us improve translations or support new languages, please post [an issue](https://github.com/yk4to/EjectKey/issues) or [a pull request](https://github.com/yk4to/EjectKey/pulls).

Open `EjectKey/Localizable.xcstrings` in Xcode to edit translations or add a language.

## Coding Style

Please match the existing coding style as much as possible.

The code is formatted with swift-format, which comes with Xcode. Format your changes before opening a pull request:

```sh
xcrun swift-format format --in-place --parallel --recursive EjectKey
```

## Pull requests

Use [Conventional Commits](https://www.conventionalcommits.org) for titles, such as `fix: Hide volumes that Finder does not show`. A scope is optional, as in `fix(menu): …`. They appear in the release notes and in the update window of the app, so describe what changes for the user.

A label decides where a pull request appears. Choose it by what users notice, not by the type in the title: a `perf` or `refactor` change that users notice is an `enhancement`. If you cannot add one, a maintainer will do it.

| Label | Use for | In the release notes |
|---|---|---|
| `enhancement` | New features and improvements | Enhancements |
| `bug` | Bug fixes | Bug Fixes |
| `localization` | Translations | Localization |
| `chore` | Refactoring, dependencies, CI | Not shown |
| `documentation` | Documentation | Not shown |
| `skip-changelog` | Anything else users do not need to know | Not shown |

## Releases

Every push to `main` replaces the draft release, so changes made to the draft on GitHub are lost. Write the introduction in `.github/release-notes.md` instead. It is placed above the generated list.

1. Set the version in `version.txt` and rewrite `.github/release-notes.md` for it.
2. After the changes are merged, wait for the build to update the draft.
3. Check the draft and publish it. The last line holds the signature for updates, so leave it as it is.

## License

This project is licensed under the MIT license, and so will your contributions.
