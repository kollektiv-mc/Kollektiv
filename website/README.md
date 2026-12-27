# website

Kollektiv's home page: the lockup and three buttons, to Konnekt, Kommands and
GitHub. Plain HTML and CSS, no build step. It stands in until the site is
designed again from scratch. Open `index.html` in a browser, or serve the
directory:

```sh
python3 -m http.server -d website
```

## What is here

| Path | What it is |
|---|---|
| `index.html` | The one page |
| `styles.css` | Layout, and the two sizes the token set does not hold |
| `tokens.css` | **Generated.** Custom properties from `design/tokens.json`. Do not edit |
| `gen-tokens.py` | Writes `tokens.css` from the token source |
| `assets/img/favicon-16.png`, `favicon-32.png`, `favicon.png` | The app icon from `design/brand/`, rendered at 16, 32 and 256 px; the 16 from its own 16 px cut |
| `assets/img/lockup.svg` | A copy of `design/brand/lockup-on-dark.svg` |
| `assets/fonts/` | Schibsted Grotesk Regular as woff2, self-hosted, with its OFL licence beside it |

## How it is styled

The site is a consumer of `design/tokens.json` like every product is, but it
lives in the repo that holds the source, so `gen-tokens.py` reads the file
directly instead of a vendored copy. The custom-property names match what
Konnekt's generator emits for its own website.

`styles.css` never declares a colour or restates a token. Two kinds of colour
sit outside it: the `theme-color` meta tag in `index.html`, which restates
`bg-base`, and the favicons and lockup. Re-copy those when `design/brand/`
changes; nothing checks that they match.

`type.family` also names Satoshi and Excon, whose licence forbids committing
the files. The page does not use them.

## Checks

`.claude/suite.json` declares `gen-tokens.py` as a generator whose output is
committed, so `.claude/suite-check.py` fails when `tokens.css` is stale or
hand-edited, and an invariant greps `styles.css` for literal colours. CI runs
the same clean-diff check, and `scripts/check-copy.sh` checks the page for em
dashes.

## Where it is published

Cloudflare Pages deploys `main` to <https://kollektiv-adm.pages.dev> and gives
every other branch a preview. It is configured outside this repo.

## What is not here

- **A light theme.** The page has no theme switcher, so the generator emits
  dark only.
