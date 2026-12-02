# Badge Extension For Quarto

`badge` is an extension for Quarto to provide a shortcode to display styled badges for software versions, feature status, or any other categorised information.

Define each kind of badge once under `extensions.badge.badges`, then write `{{< badge key value >}}` wherever the label belongs, including inside a heading.

## Installation

```bash
quarto add mcanouil/quarto-badge@3.0.2
```

This will install the extension under the `_extensions` subdirectory.

If you're using version control, you will want to check in this directory.

## Turning the extension off

Set `enabled: false` under `extensions.badge` in the front matter of a page.
The `badge` shortcode then returns nothing on that page.

```yaml
extensions:
  badge:
    enabled: false
```

## Documentation

The full documentation lives at <https://m.canouil.dev/quarto-badge/>: every option, the validation rules, and each feature rendered.

[`example.qmd`](example.qmd) is a short, standalone starting point you can copy.

## Licence

[MIT](https://github.com/mcanouil/quarto-badge?tab=MIT-1-ov-file#readme).
