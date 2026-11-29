source "https://rubygems.org"

# The static-site generator that turns this folder into a website
gem "jekyll", "~> 4.4"

group :jekyll_plugins do
  gem "jekyll-feed", "~> 0.17"
  gem "jekyll-seo-tag", "~> 2.8"
  gem "jekyll-sitemap", "~> 1.4"
end

# Needed on newer Ruby versions (no longer bundled with Ruby itself)
gem "webrick", "~> 1.8"   # local web server for `jekyll serve`
gem "csv"
gem "base64"
gem "bigdecimal"
gem "logger"

# Only used by scripts/translate.rb (Japanese drafts via the Claude API).
# Not needed to build the site; the deploy workflow skips this group.
group :translate do
  gem "anthropic"
end
