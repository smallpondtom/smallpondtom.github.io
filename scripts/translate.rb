# frozen_string_literal: true
#
# Draft Japanese translations of the site's content with Claude, for you to review.
#
#   bundle exec ruby scripts/translate.rb --check           list what is missing or out of date (free, no API call)
#   bundle exec ruby scripts/translate.rb                   translate everything that has no Japanese yet
#   bundle exec ruby scripts/translate.rb --stale           ...and also redo items whose English changed since
#   bundle exec ruby scripts/translate.rb --mark-reviewed   accept the current Japanese as up to date
#                                                           (e.g. after you fixed a typo in the English)
#   bundle exec ruby scripts/translate.rb --prune           delete Japanese entries whose English no longer exists
#   bundle exec ruby scripts/translate.rb --post _posts/2027-01-15-my-post.md [--force]
#                                                           translate one blog post into _posts/ja/
#
# Results are written into _data/ja/*.yml (or _posts/ja/). Nothing is published until
# you commit and push, so check the Japanese first (`git diff`), fix what you like, then commit.
#
# Needs an Anthropic API key:  export ANTHROPIC_API_KEY=sk-ant-...   (see README.md)

require "bundler/setup"
require "optparse"
require_relative "i18n_common"

I = I18nCommon
$stdout.sync = true
MODEL = :"claude-opus-5-5"

options = { mode: :translate }
OptionParser.new do |o|
  o.banner = "Usage: bundle exec ruby scripts/translate.rb [options]"
  o.on("--check", "Only list what needs translating") { options[:mode] = :check }
  o.on("--stale", "Also re-translate items whose English changed") { options[:stale] = true }
  o.on("--mark-reviewed", "Mark current Japanese as up to date") { options[:mode] = :mark }
  o.on("--prune", "Remove Japanese entries with no English entry") { options[:mode] = :prune }
  o.on("--post PATH", "Translate one blog post into _posts/ja/") { |p| options[:mode] = :post; options[:post] = p }
  o.on("--force", "With --post: overwrite an existing Japanese post") { options[:force] = true }
end.parse!

# ----------------------------------------------------------------------------- helpers

def describe(item)
  label = item[:key].to_s.gsub(/\s+/, " ")
  label = "#{label[0, 70]}…" if label.length > 71
  "#{item[:status].to_s.ljust(7)} #{item[:col].ljust(20)} #{label}"
end

def glossary_text
  g = I.load_yaml(File.join(__dir__, "glossary.yml")) || {}
  terms = (g["terms"] || {}).map { |en, ja| "- #{en} → #{ja}" }.join("\n")
  keep = (g["keep"] || []).map { |k| "- #{k}" }.join("\n")
  "Preferred terms:\n#{terms}\n\nNever translate (keep exactly as written):\n#{keep}"
end

SYSTEM_PROMPT = <<~PROMPT
  You translate content for the personal academic website of Tomoki Koike, an aerospace
  engineering researcher (model reduction, scientific machine learning) at Georgia Tech,
  from English into natural Japanese. Readers are Japanese researchers, students and recruiters.

  Style:
  - Prose (bio, news, summaries, blog posts): polite です・ます調, clear and concise, the way a
    Japanese researcher would write about their own work. Not a word-for-word translation.
  - Short labels, job titles, CV bullet points: concise noun phrases or 体言止め, no です・ます.
  - Use full-width Japanese punctuation（、。（）：）in Japanese text; keep half-width for numbers,
    units, code, math and Latin names. Put a half-width space between Japanese and Latin words
    only where it reads naturally (e.g. 「SparseModesNet を開発」).
  - US places: write like 「米国ジョージア州アトランタ」.

  Keep exactly as written: Markdown syntax, link URLs, HTML tags (e.g. <sub>τ</sub>), **bold** markers,
  LaTeX math ($...$, $$...$$), code, Liquid tags ({% ... %}), paper and talk titles, software and
  method names, people's names, conference and organization names unless the glossary gives a
  Japanese form. Translate link text only when it is ordinary words, not a name or title.

  #{glossary_text}
PROMPT

OUTPUT_SCHEMA = {
  type: "object",
  properties: {
    segments: {
      type: "array",
      items: {
        type: "object",
        properties: { id: { type: "string" }, text: { type: "string" } },
        required: %w[id text],
        additionalProperties: false,
      },
    },
  },
  required: ["segments"],
  additionalProperties: false,
}.freeze

def client
  require "anthropic"
  @client ||= Anthropic::Client.new
rescue ArgumentError, Anthropic::Errors::Error => e
  abort "Could not create the Anthropic client (#{e.message}).\n" \
        "Set your API key first:  export ANTHROPIC_API_KEY=sk-ant-...   (see README.md)"
end

# Stream a request (long outputs can take a while) and return the final message text.
def ask_claude(user_content, json: false)
  params = {
    model: MODEL,
    max_tokens: 64_000,
    system_: SYSTEM_PROMPT,
    messages: [{ role: "user", content: user_content }],
    # If the request is ever declined by a safety classifier, retry on a fallback model.
    fallbacks: :default,
    betas: ["server-side-fallback-2026-07-01"],
  }
  params[:output_config] = { format_: { type: :json_schema, schema: OUTPUT_SCHEMA } } if json
  print "Asking Claude (#{MODEL})… "
  message = client.beta.messages.stream(**params).accumulated_message
  puts "done."
  case message.stop_reason
  when :refusal then abort "Claude declined this request (#{message.stop_details&.category}). Nothing was written."
  when :max_tokens then abort "The response was cut off (too long). Try translating fewer items at a time."
  end
  message.content.select { |b| b.type == :text }.map(&:text).join
rescue Anthropic::Errors::AuthenticationError
  abort "The API key was rejected. Check ANTHROPIC_API_KEY."
rescue Anthropic::Errors::RateLimitError
  abort "Rate limited by the API. Wait a minute and run the script again."
rescue Anthropic::Errors::APIConnectionError => e
  abort "Could not reach the API (#{e.message}). Check your internet connection."
rescue Anthropic::Errors::APIStatusError => e
  abort "The API returned an error: #{e.message}"
end

# Flatten a value into translatable text segments, and rebuild it afterwards.
#   "text"                  -> [[id, "text"]]
#   ["a", "b"]              -> [[id.0, "a"], [id.1, "b"]]
#   [{name:, detail:}, ...] -> [[id.0.name, ...], [id.0.detail, ...], ...]
def flatten(id, value)
  case value
  when String then [[id, value]]
  when Array then value.each_with_index.flat_map { |v, i| flatten("#{id}.#{i}", v) }
  when Hash then value.flat_map { |k, v| flatten("#{id}.#{k}", v) }
  else []
  end
end

def rebuild(id, value, out)
  case value
  when String then out.fetch(id)
  when Array then value.each_with_index.map { |v, i| rebuild("#{id}.#{i}", v, out) }
  when Hash then value.to_h { |k, v| [k, rebuild("#{id}.#{k}", v, out)] }
  else value
  end
end

def english_entry(en, item)
  return en["profile"] if item[:col] == "profile"

  item[:entry]
end

# ----------------------------------------------------------------------------- blog posts

def translate_post(path, force)
  abort "No such file: #{path}" unless File.exist?(path)
  abort "#{path} is already in _posts/ja/." if path.include?("_posts/ja/")
  out_path = File.join(I::ROOT, "_posts", "ja", File.basename(path))
  if File.exist?(out_path) && !force
    abort "#{out_path.sub("#{I::ROOT}/", '')} already exists. Use --force to overwrite it."
  end

  source = File.read(path)
  prompt = <<~TXT
    Translate this Jekyll blog post (Markdown with YAML front matter) into Japanese.
    - Return the complete file and nothing else: no explanation, no surrounding code fence.
    - Front matter: translate only the values of title, description, image_alt, image_caption and
      tags; keep every other key and value (dates, paths, `math: true`, ...) exactly the same.
      Translate comments after # too.
    - Keep `<!--more-->`, code blocks, math and Liquid tags as they are, but translate the
      human-readable alt="..." and caption="..." text inside {% include figure.html %} tags.
    - If the text mentions its own file path `_posts/<name>.md`, change it to `_posts/ja/<name>.md`.

    #{source}
  TXT
  text = ask_claude(prompt).strip.sub(/\A```[a-z]*\n/, "").sub(/\n```\z/, "")
  abort "Unexpected output (no front matter). Nothing was written." unless text.start_with?("---")

  FileUtils.mkdir_p(File.dirname(out_path))
  File.write(out_path, "#{text}\n")
  puts "Wrote #{out_path.sub("#{I::ROOT}/", '')}. Review it, then preview with `bundle exec jekyll serve`."
end

# ----------------------------------------------------------------------------- main

if options[:mode] == :post
  translate_post(options[:post], options[:force])
  exit
end

en, ja = I.load_all
items = I.status(en, ja)
todo = items.select { |i| %i[missing partial].include?(i[:status]) }
stale = items.select { |i| i[:status] == :stale }
orphans = items.select { |i| i[:status] == :orphan }

if options[:mode] == :check
  if items.empty?
    puts "Everything has a Japanese translation and is up to date."
  else
    puts "missing = no Japanese yet · partial = some fields missing · stale = English changed since translating · orphan = Japanese with no English\n\n"
    items.each { |i| puts "  #{describe(i)}" }
    puts "\nNext: `bundle exec ruby scripts/translate.rb` drafts missing ones" \
         "#{stale.any? ? '; add --stale to redo changed ones, or --mark-reviewed if the Japanese is still right' : ''}" \
         "#{orphans.any? ? '; --prune removes orphans' : ''}."
  end
  exit
end

# Load (or start) each Japanese file we may change.
files = %w[profile news publications projects experience]
jdata = files.to_h { |f| [f, ja[f] || (%w[news experience].include?(f) || f == "profile" ? {} : [])] }
changed = {}

col_for = ->(name) { I::COLLECTIONS.find { |c| c[:name] == name } }
ja_list_for = lambda do |col|
  d = jdata[col[:file]]
  if col[:ja_path]
    d[col[:ja_path]] ||= []
  else
    d
  end
end

if options[:mode] == :prune
  orphans.each do |o|
    col = col_for.call(o[:col])
    ja_list_for.call(col).reject! { |j| j["en"].to_s == o[:key] }
    changed[col[:file]] = true
    puts "removed  #{describe(o)}"
  end
  puts "No orphaned entries." if orphans.empty?
elsif options[:mode] == :mark
  stale.each do |s|
    if s[:col] == "profile"
      (jdata["profile"]["source_hash"] ||= {})[s[:key]] = I.source_hash(en["profile"], [s[:key]])
      changed["profile"] = true
    else
      col = col_for.call(s[:col])
      j = ja_list_for.call(col).find { |x| x["en"].to_s == s[:key] }
      j["source_hash"] = I.source_hash(s[:entry], col[:fields])
      changed[col[:file]] = true
    end
    puts "reviewed #{describe(s)}"
  end
  puts "Nothing is out of date." if stale.empty?
else
  work = todo + (options[:stale] ? stale : [])
  if work.empty?
    puts "Nothing to translate.#{stale.any? ? " (#{stale.size} item(s) changed in English: use --stale or --mark-reviewed.)" : ''}"
    exit
  end
  puts "Translating #{work.size} item(s):"
  work.each { |w| puts "  #{describe(w)}" }

  segments = []
  work.each_with_index do |w, n|
    src = english_entry(en, w)
    w[:fields].each do |f|
      flatten("#{n}.#{f}", src[f]).each do |id, text|
        segments << { id: id, context: "#{w[:col]} · #{f}", text: text }
      end
    end
  end

  payload = "Translate each segment's `text` into Japanese. Return every segment with the same `id`.\n" \
            "`context` says where the text appears on the site.\n\n#{JSON.pretty_generate(segments: segments)}"
  result = JSON.parse(ask_claude(payload, json: true))
  out = result.fetch("segments").to_h { |s| [s["id"], s["text"]] }
  missing_ids = segments.map { |s| s[:id] } - out.keys
  abort "The response skipped #{missing_ids.size} segment(s) (#{missing_ids.first(3).join(', ')}). Nothing was written; please run again." if missing_ids.any?

  work.each_with_index do |w, n|
    src = english_entry(en, w)
    translated = w[:fields].to_h { |f| [f, rebuild("#{n}.#{f}", src[f], out)] }
    if w[:col] == "profile"
      jdata["profile"].merge!(translated)
      hashes = (jdata["profile"]["source_hash"] ||= {})
      w[:fields].each { |f| hashes[f] = I.source_hash(en["profile"], [f]) }
      changed["profile"] = true
    else
      col = col_for.call(w[:col])
      list = ja_list_for.call(col)
      j = list.find { |x| x["en"].to_s == w[:key] }
      unless j
        j = { "en" => w[:key] }
        list << j
      end
      j.merge!(translated)
      j["source_hash"] = I.source_hash(src, col[:fields])
      list.map! { |x| x.equal?(j) ? I.ordered(j, col[:fields]) : x }
      changed[col[:file]] = true
    end
  end
end

changed.each_key do |f|
  data = jdata[f]
  data = data.reject { |k, _| k == "source_hash" }.merge("source_hash" => data["source_hash"]) if f == "profile" && data["source_hash"]
  I.write_ja(f, data)
  puts "updated  _data/ja/#{f}.yml"
end
puts "\nReview the Japanese with `git diff _data/ja`, edit anything you like, then commit." if changed.any? && options[:mode] == :translate
