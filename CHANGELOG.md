# Changelog

## Unreleased

- fix: A wrong option no longer makes Quarto 2 end with an error. Both versions of Quarto now show a warning and write the page. (#74)

## 3.2.0 (2026-12-29)

- fix: Keep the table of contents link of a heading that holds a badge with an `href`. (#6)

## 3.1.0 (2026-12-02)

- feat: Add the `enabled` option to turn the extension off on a page.

## 3.0.2 (2026-12-01)

### Bug Fixes

- fix: Report a missing key in the `badge` shortcode once. The shortcode no longer adds a second warning to the schema check message.

### Build

- build: Update the vendored schema check modules.

## 3.0.1 (2026-11-17)

### Bug Fixes

- fix: Give a badge with no `class` and no `colour` a readable default. It takes the page's body colours in reverse, so it is as readable as the body text in light and dark modes. (#57)

### Build

- build: Require Quarto 1.11.9 or later.

## 3.0.0 (2026-09-23)

### New Features

- feat: Move the configuration to `extensions.badge.badges` and the overrides to `extensions.badge.overrides`. An extension keeps its options at `extensions.<name>.<option>`, and the old shapes are removed rather than deprecated, so a document that used them must be updated. (#54)

### Bug Fixes

- fix: Stop reporting every badge an author defines as an unrecognised key. The schema described an option named after the extension, which matched nothing a document writes. (#54)
- fix: Gate the options check on the html format so non-acting formats stay silent. (#54)
- fix: Report a key nested inside an option as a warning rather than an error, so one nested typo does not invalidate the whole configuration. This matches how the extension already reports an unknown key at the top of its own block. (#54)

### Documentation

- docs: Serve the extension's social card as the Open Graph image, so a shared link shows the card rather than the first image on the page. (#51)

### Refactoring

- build: Update the vendored Lua modules to 2.3.0, which includes the `schema-check` fix for an extension whose entry points are in a subdirectory. A module no longer carries a version line in its header, so its checksum changes only when its code changes. (#52)
- build: Fetch the schema validator from a Quarto Wizard release asset rather than a raw path inside its repository, which a refactor could move without notice. The vendored file is unchanged. (#53)
- build: Update the vendored Lua modules to 2.5.0, which adds the accessors that read what the schema resolves an option, an element's attributes and a format's options to. The schema validator moves to its own release train and is pinned at `schema-v2.2.0`, which accepts only `true` and `false` as a boolean. (#54)

## 2.6.1 (2026-09-07)

### Bug Fixes

- fix: The `badge` shortcode no longer stops the render when it is called with no arguments. It reports the missing key and renders nothing. (#49)

## 2.6.0 (2026-09-07)

### New Features

- feat: Check the document configuration against the extension schema and report what it does not accept. (#45)

## 2.5.2 (2026-08-02)

### Refactoring

- refactor: Target the Quarto Wizard v2 extension schema in `_schema.yml`, renaming `min-items` to `minItems`.

## 2.5.1 (2026-08-01)

### Documentation

- docs: Add a documentation website under `docs/`, built on the `atelier` project type and published to <https://m.canouil.dev/quarto-badge/>.
- docs: Trim `README.md` to a landing page pointing at the website, and `example.qmd` to a short starting point to copy.
- docs: Add the Pages workflow, which renders `docs/` on pull requests and deploys it from the release tag.
- docs: Add the Quarto Extensions Updates workflow, scanning `docs` for the website's own dependencies.

## 2.5.0 (2026-05-31)

### New Features

- feat: Add `icon` configuration option for a Bootstrap icon prefix shown before the badge value.
- feat: Add `target` configuration option for the link target attribute, automatically setting `rel="noopener noreferrer"` for `_blank`.
- feat: Add `title` configuration option for a hover tooltip, with `{{value}}` placeholder support.
- feat: Validate `colour` against CSS named colours, hex, `rgb`/`rgba`, `hsl`/`hsla`, `hwb`, `lab`, `lch`, `oklab`, `oklch`, and `color()` values; invalid values are warned and ignored.
- feat: Validate `href` (after `{{value}}` substitution) and reject malformed or disallowed-scheme URLs with a warning.
- feat: Support per-document badge overrides via the `badge-overrides` metadata key; entries override matching `key` values from the base configuration and new keys are appended.

### Bug Fixes

- fix: Warn when the badge shortcode is invoked with a key that is not configured (previously rendered an empty element silently).
- fix: HTML-escape the badge value, `href` attribute, `{{value}}` substitution result, and `class`/`title` attributes to prevent attribute injection.

### Refactoring

- refactor: Synchronise shared modules (`string.lua`, `logging.lua`, `metadata.lua`, `pandoc-helpers.lua`) with the canonical source and add `colour.lua` for colour validation.

### Documentation

- docs: Document new configuration options, validation behaviour, and document-level overrides in README and example.
- docs: Extend `_schema.yml` with the new properties and the `badge-overrides` key.

## 2.4.1 (2026-04-15)

### Refactoring

- refactor: Synchronise shared module (`logging.lua`) with canonical version.

### Documentation

- docs: Remove version pinning from example URLs in README and example.

## 2.4.0 (2026-03-23)

### Refactoring

- refactor: Replace monolithic `utils.lua` with focused modules (`string.lua`, `logging.lua`, `metadata.lua`, `pandoc-helpers.lua`, `html.lua`, `paths.lua`, `colour.lua`).

## 2.3.0 (2026-02-21)

### New Features

- feat: Add _schema.yml for configuration validation and IDE support (#24).

## 2.2.2 (2026-02-11)

### Bug Fixes

- fix: Update copyright year.

## 2.2.1 (2025-12-03)

### Bug Fixes

- fix: Use british english spelling.

## 2.2.0 (2025-10-25)

### Documentation

- docs: Update author information in example.qmd.
- docs: Add output section for example.qmd in README.
- docs: Update installation section and enhance usage examples.
- docs: Update installation and usage sections in README and example.

## 2.1.0 (2025-10-24)

### Refactoring

- refactor: Use module and enhance logging utilities (#19).

## 2.0.2 (2025-04-05)

### Bug Fixes

- fix: Add output-file option.

## 2.0.1 (2025-04-05)

### New Features

- feat: Add CITATION file for project citation.

### Bug Fixes

- fix: Switch to deploy from GitHub Actions (#14).

### Documentation

- docs: Change note to caution.

## 2.0.0 (2023-12-10)

### Refactoring

- refactor: Rewrite the whole API (#10).

## 1.2.0 (2023-10-19)

### Bug Fixes

- fix: "v" no longer hardcoded (#5).

## 1.1.0 (2023-08-06)

### New Features

- feat: Make badge clickable to access changelog (#3).

## 1.0.0 (2023-06-22)

### New Features

- feat: Add new parameters to control badges.

## 0.2.1 (2023-06-20)

### Bug Fixes

- fix: Better alignment of the badge with the text.

## 0.2.0 (2023-06-20)

### Bug Fixes

- fix: Default when no version provided in yaml.
- fix: Hide badges from TOC.
- fix: Add toc.

## 0.1.0 (2023-06-20)

### Bug Fixes

- fix: Remove prefix.
