# HTML validation

Checked with html-validate 8 (default `html-validate:recommended` rules), run over every `.html` file under `web/` and `docs/`:

```bash
npx --yes html-validate@8 "web/**/*.html" "docs/**/*.html" --formatter json
```

**Result:** 55 files, 654 errors, 0 warnings. No file is clean. Nothing was fixed in this pass, because the brief was docs and checks with no code behaviour changes.

| Rule | Count | What it means |
| --- | --- | --- |
| `no-inline-style` | 431 | `style=` attributes in the markup. Style, not structure. |
| `doctype-style` | 55 | Doctype written in a non-standard form. Harmless. |
| `element-permitted-content` | 47 | An element holds something the spec does not allow inside it. Worth fixing. |
| `attr-quotes` | 33 | Unquoted attribute values. Style. |
| `wcag/h63` | 32 | Heading elements with a missing or clashing scope. Accessibility. |
| `aria-label-misuse` | 10 | `aria-label` on an element that does not support it. Accessibility. |
| `no-trailing-whitespace` | 8 | Style. |
| `text-content` | 8 | Text where the spec wants something else. |
| `no-implicit-button-type` | 7 | Buttons with no `type`. Check they do not submit a form. |
| `element-required-content` | 6 | A required child element is missing. Worth fixing. |
| `element-required-attributes` | 3 | A required attribute is missing. Worth fixing. |
| `element-permitted-parent` | 3 | An element sits in a parent the spec does not allow. Worth fixing. |

The structural rules (permitted content, required content, required attributes, permitted parent) account for 59 errors. Those are the ones to fix first, in a separate PR, after a look in a browser.
