# smallpondtom.github.io

Personal academic website of Tomoki Koike, built with [Jekyll](https://jekyllrb.com) (a static-site
generator that GitHub Pages supports natively) and plain HTML/CSS/JS. There's no Node.js, no
framework, and no build tools to learn.

> **The one-sentence mental model:** you edit text files (`.yml` for content, `.md` for blog posts),
> Jekyll stitches them into HTML pages, and GitHub publishes the result every time you push.

---

## 1. Where things live

```
_data/                  ← YOUR CONTENT (edit these most of the time)
  profile.yml           name, one-line bio, about paragraphs, interests, links, headshot
  news.yml              short news items on the home page
  publications.yml      papers (featured: true → shown on the home page)
  projects.yml          software / projects (featured: true → home page)
  experience.yml        CV timeline: education, roles, talks, awards, skills
  navigation.yml        top navigation bar (English + Japanese labels)
  i18n.yml              the site's own words (buttons, headings) in English and Japanese
  ja/                   ← JAPANESE translations of the files above (see section 6)

_posts/                 ← BLOG POSTS, one Markdown file per post
  ja/                   Japanese posts (same file name = translation of the English post)
assets/
  img/                  images (put blog images in assets/img/blog/)
  files/                downloadable files, e.g. curriculum_vitae.pdf
  css/main.css          all styling. Colors & fonts are at the very top.
  js/main.js            dark-mode toggle, mobile menu, copy buttons

index.html              home page layout (pulls from _data/)
pages/                  Publications, Projects, CV, and Blog pages (English)
ja/                     the same pages in Japanese (just titles; bodies are shared)
scripts/translate.rb    drafts Japanese translations with Claude (section 6)
_layouts/ _includes/    reusable HTML building blocks (rarely need touching)
_config.yml             site settings (URL, analytics, plugins)
.github/workflows/      the script GitHub runs to publish the site
```

**Rule of thumb:** if you're changing *what* the site says, look in `_data/` or `_posts/`.
If you're changing *how it looks*, look in `assets/css/main.css`.

---

## 2. One-time setup on your Mac

You need **Ruby** (the language Jekyll is written in). macOS ships an old Ruby (2.6) that's too old
and shouldn't be modified, so install a separate one with [Homebrew](https://brew.sh) (already on your Mac).

```bash
# 1) Install Ruby 3.3 (this doesn't touch the system Ruby)
brew install ruby@3.3

# 2) Put it first on your PATH so `ruby`/`bundle` use it. Run once, then open a new terminal.
echo 'export PATH="/opt/homebrew/opt/ruby@3.3/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc

# 3) Check: should print "ruby 3.3.x"
ruby -v

# 4) Install Jekyll and plugins for this project (into ./vendor, which is git-ignored)
cd ~/Dev/personal/smallpondtom.github.io
bundle config set --local path vendor/bundle
bundle install
```

> Steps 1 and 4 have already been done on this machine. You only need step 2 (the PATH line).

---

## 3. Preview the site locally (live reload)

```bash
cd ~/Dev/personal/smallpondtom.github.io
bundle exec jekyll serve --livereload
```

Open **http://localhost:4000**. Leave the command running. Every time you save a file, the page
rebuilds and the browser refreshes by itself. Press **Ctrl+C** to stop.

Good to know:

- Changes to **`_config.yml`** need a restart (Ctrl+C, then run the command again).
- To preview **draft posts** that aren't published yet: put them in a `_drafts/` folder and add `--drafts`.
- If something looks broken, the terminal running `jekyll serve` prints the error, usually a YAML
  indentation problem or a missing quote. See *Troubleshooting* below.

---

## 4. Publish to GitHub Pages

The site builds and deploys automatically through **GitHub Actions** (`.github/workflows/pages.yml`).

**One-time switch:** on GitHub, open the repo → **Settings → Pages → Build and deployment → Source**
and choose **GitHub Actions**. (Your repo previously used "Deploy from a branch" with a remote theme.)

Then, every time you want to publish:

```bash
git add -A
git commit -m "Update publications"
git push
```

Watch progress under the repo's **Actions** tab. In about 1–2 minutes the site is live at
**https://smallpondtom.github.io**. If a deploy fails, click the red ❌ run to see the error.

---

## 5. Everyday editing recipes

### Add a publication
Open `_data/publications.yml`, copy an existing block (from `- title:` down to the next `- title:`),
paste it at the **top**, and edit. Set `featured: true` to show it on the home page (the home page
shows up to 4 featured papers). Unused links can simply be deleted.

```yaml
- title: My New Paper
  authors: "**Tomoki Koike** and Elizabeth Qian"
  venue: Journal of Computational Physics
  venue_short: JCP
  date: Mar 2027
  year: 2027
  featured: true
  image: assets/img/my_new_paper.png
  summary: One or two sentences about the contribution.
  tags: [operator inference, stability]
  links:
    paper: https://doi.org/...
    code: https://github.com/smallpondtom/...
  bibtex: |-
    @article{koike2027new,
      title = {My New Paper},
      ...
    }
```

### Add a project
Same idea in `_data/projects.yml`. Mark ~4 projects `featured: true` for the home page.

### Update your CV timeline
Edit `_data/experience.yml`. Entries with `highlight: true` also appear on the home page.
Replace `assets/files/curriculum_vitae.pdf` with your latest PDF (keep the same filename, or
update `cv:` in `_data/profile.yml`).

### Add news
Add a line at the top of `_data/news.yml`. Change `show_on_home` to show more or fewer items.

### Add or replace images
1. Drop the file into `assets/img/` (or `assets/img/blog/` for posts).
2. Reference it by path, e.g. `image: assets/img/my_figure.png`.

Keep images web-sized: **~1600px wide is plenty**, ideally under ~500 KB. On a Mac you can shrink one with:

```bash
sips -Z 1600 -s format jpeg -s formatOptions 82 big_figure.png --out assets/img/my_figure.jpg
```

### Write a blog post
Create a file in `_posts/` named **`YYYY-MM-DD-short-title.md`**, e.g. `_posts/2027-01-15-streaming-svd.md`:

```markdown
---
title: "Streaming SVD in 10 minutes"
description: One-sentence preview shown on the blog list and home page.
tags: [numerical linear algebra]
math: true            # only if you use LaTeX
image: assets/img/blog/streaming-svd.png   # optional cover image
---

Your text in **Markdown**. Inline math: $Ax = b$. Display math:

$$ \min_x \|Ax - b\|_2 $$

{% include figure.html src="assets/img/blog/plot.png" caption="Figure 1. A caption." %}
```

The newest post is automatically highlighted on the home page. See
`_posts/2026-11-29-hello-world.md` for a full example with code, math, quotes, and figures.
(Feel free to delete it once you've written your own.)

### Change colors or fonts
Everything is defined at the top of `assets/css/main.css` under **DESIGN TOKENS**:
`--bg`, `--text`, `--accent`, … for light mode, and the same names again for dark mode.
Dark mode is the default for visitors (set by `data-theme="dark"` in `_layouts/default.html`; the
toggle button lets them switch to light). Fonts are `--font-body` (JetBrains Mono), `--font-head` (Raleway), and `--font-serif`
(Source Serif 4). For a serif font in blog posts, set `--font-prose: var(--font-serif);`.

### Change the navigation bar
Edit `_data/navigation.yml`.

---

## 6. The Japanese version (日本語版)

The site has a Japanese copy under **/ja/** (e.g. `smallpondtom.github.io/ja/`). The
**日本語 / EN** button in the top bar switches language, stays on the same page, and is remembered
for next time, just like the dark-mode button.

### How it works
- English content stays where it is (`_data/*.yml`, `_posts/`).
- Japanese lives in **`_data/ja/*.yml`**, which holds **only the translated fields**. Each entry's
  `en:` line is the English text it translates (a paper's title, a news item's text, …).
- **Anything without a Japanese version is shown in English.** Nothing ever breaks: a new paper
  simply appears in English on the Japanese site until it's translated.
- Paper titles, authors, abstracts and BibTeX stay in English on purpose (academic norm);
  summaries, news, your bio and the CV are translated.
- The site's own words (buttons, headings) are in `_data/i18n.yml`; menu labels in `_data/navigation.yml`.

### Day-to-day workflow
1. Edit the **English** as usual and preview. While `jekyll serve` runs, the terminal shows a reminder
   like `Japanese: 2 item(s) not translated yet` whenever something lacks Japanese.
2. See exactly what's missing (free, no API call):
   ```bash
   bundle exec ruby scripts/translate.rb --check
   ```
3. Let Claude draft the Japanese:
   ```bash
   bundle exec ruby scripts/translate.rb
   ```
4. Review it: `git diff _data/ja`, or open `http://localhost:4000/ja/`. Edit `_data/ja/*.yml` by hand
   wherever you'd phrase it differently, then commit and push as usual.

Other options:

| Command | What it does |
| --- | --- |
| `bundle exec ruby scripts/translate.rb --stale` | Also re-translates items whose **English changed** since they were translated (overwrites those Japanese entries) |
| `bundle exec ruby scripts/translate.rb --mark-reviewed` | English changed but the Japanese is still fine (e.g. a typo fix): mark it up to date without re-translating |
| `bundle exec ruby scripts/translate.rb --prune` | Remove Japanese entries whose English entry was deleted |
| `bundle exec ruby scripts/translate.rb --post _posts/2027-01-15-my-post.md` | Translate a blog post into `_posts/ja/2027-01-15-my-post.md` (add `--force` to overwrite) |

Tips:
- Preferred terms (e.g. モデル縮約, オペレータ推論) are in **`scripts/glossary.yml`**. Edit it to change
  how the script words things.
- You can always write or fix Japanese by hand, no script needed. For a new item, copy an existing
  entry in `_data/ja/…`, paste the English text exactly into `en:`, and delete its `source_hash` line.
- To show your name in kanji/kana under your romanized name on the Japanese home page, add
  `name_local: …` to `_data/ja/profile.yml`.
- A Japanese blog post is linked to its English version when both files have the **same file name**.
  Posts that exist in only one language are listed on both blogs with a small language badge.

### One-time setup for the translation script
The script uses the **Claude API** (model `claude-opus-5-5`), which needs an API key and is billed
per use. Translating a few news items or a paper summary costs a few cents; a long blog post
somewhat more.

1. Create an account and key at **https://console.anthropic.com** → *API Keys* → *Create Key*,
   and add a payment method or credits under *Billing*.
2. Save the key in your shell (replace the placeholder), then open a new terminal:
   ```bash
   echo 'export ANTHROPIC_API_KEY="sk-ant-...your key..."' >> ~/.zshrc
   ```
3. The `anthropic` Ruby gem is already in the `Gemfile` (only for this script; GitHub's build skips it).
   If `bundle exec ruby scripts/translate.rb` says it's missing, run `bundle install`.

Keep the key private: never put it in a file inside this repository.

---

## 7. Troubleshooting

| Symptom | Fix |
| --- | --- |
| `mapping values are not allowed in this context` | A YAML value contains `: `. Wrap the whole value in quotes, e.g. `org: "Georgia Tech (lecturer: Dr. X)"`. |
| `did not find expected key` | Indentation is off. YAML uses **spaces, never tabs**; align with the block above. |
| `bundle: command not found` or `ruby 2.6` shows up | The PATH line from step 2 isn't active. Open a new terminal or run `source ~/.zshrc`. |
| Port 4000 already in use | Another server is running. Stop it, or use `bundle exec jekyll serve --port 4001`. |
| Japanese page shows English text | That item has no translation yet (or its English changed). Run `bundle exec ruby scripts/translate.rb --check`. |
| The site keeps jumping to the Japanese (or English) page | That's the remembered language choice. Click **EN** / **日本語** in the top bar to change it. |
| Live site didn't change | Check the **Actions** tab for a failed run, then hard-refresh the browser (⌘⇧R). |

---

## Credits
Design and code © Tomoki Koike. Fonts from Google Fonts. Math rendering by KaTeX.
