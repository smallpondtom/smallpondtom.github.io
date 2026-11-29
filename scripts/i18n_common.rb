# frozen_string_literal: true
#
# Shared rules for the Japanese translation layer. Used by:
#   - scripts/translate.rb       (drafts missing translations with Claude)
#   - _plugins/i18n_reminder.rb  (prints a reminder during `jekyll build/serve`)
#
# HOW TRANSLATIONS ARE MATCHED
#   English content lives in _data/*.yml. Japanese lives in _data/ja/*.yml and only
#   contains the *translated fields*. Each Japanese entry has an `en:` key holding the
#   English entry's identifying text (a paper's title, a news item's text, ...). If no
#   Japanese entry matches, or a field is missing, the site shows the English text.
#
#   `source_hash` records which English wording a translation was made from, so the
#   script can tell when English was edited later ("stale").

Encoding.default_external = Encoding::UTF_8
require "date"
require "digest"
require "fileutils"
require "json"
require "yaml"

module I18nCommon
  ROOT = File.expand_path("..", __dir__)
  DATA_DIR = File.join(ROOT, "_data")
  LANG = "ja"

  # Fields of _data/profile.yml that get translated.
  PROFILE_FIELDS = %w[position affiliation location credentials tagline headshot_alt about interests].freeze

  # Each "collection" is a list of English entries plus where its Japanese entries live.
  #   file      : data file name (without .yml), both in _data/ and _data/ja/
  #   en_list   : how to get the English entries from the parsed English file
  #   ja_path   : key inside the Japanese file holding the list (nil = the file itself is the list)
  #   key       : the English text that identifies an entry (must match the Liquid templates)
  #   fields    : which fields to translate
  COLLECTIONS = [
    { name: "news", file: "news", ja_path: "items",
      en_list: ->(d) { d && d["items"] },
      key: ->(e) { e["text"].to_s }, fields: %w[text] },
    { name: "publications", file: "publications", ja_path: nil,
      en_list: ->(d) { d },
      key: ->(e) { e["title"].to_s }, fields: %w[summary note] },
    { name: "projects", file: "projects", ja_path: nil,
      en_list: ->(d) { d },
      key: ->(e) { e["title"].to_s }, fields: %w[summary details] },
    { name: "experience sections", file: "experience", ja_path: "sections",
      en_list: ->(d) { d && d["sections"] },
      key: ->(e) { e["title"].to_s }, fields: %w[title] },
    { name: "experience entries", file: "experience", ja_path: "entries",
      en_list: ->(d) { (d && d["sections"] || []).flat_map { |s| s["entries"] || [] } },
      # Keep in sync with _includes/timeline.html: "title | org"
      key: ->(e) { "#{e['title']} | #{e['org']}" }, fields: %w[title org location points] },
  ].freeze

  module_function

  def blank?(v)
    v.nil? || (v.respond_to?(:empty?) && v.empty?)
  end

  # Short fingerprint of the English source fields an entry was translated from.
  def source_hash(entry, fields)
    src = fields.each_with_object({}) { |f, h| h[f] = entry[f] unless blank?(entry[f]) }
    Digest::SHA256.hexdigest(JSON.generate(src))[0, 10]
  end

  def ja_list(ja_data, col)
    return [] if ja_data.nil?
    list = col[:ja_path] ? ja_data[col[:ja_path]] : ja_data
    list.is_a?(Array) ? list : []
  end

  # Compare English and Japanese data. `en` is a hash of file => parsed English data,
  # `ja` the same for _data/ja. Returns a list of work items.
  #   status: :missing (no Japanese yet), :partial (some fields missing),
  #           :stale (English changed since translation), :orphan (Japanese entry with no English)
  def status(en, ja)
    items = []

    prof = en["profile"] || {}
    jprof = ja["profile"] || {}
    hashes = jprof["source_hash"].is_a?(Hash) ? jprof["source_hash"] : {}
    PROFILE_FIELDS.each do |f|
      next if blank?(prof[f])
      if blank?(jprof[f])
        items << { col: "profile", key: f, status: :missing, fields: [f] }
      elsif hashes[f] && hashes[f] != source_hash(prof, [f])
        items << { col: "profile", key: f, status: :stale, fields: [f] }
      end
    end

    COLLECTIONS.each do |col|
      entries = Array(col[:en_list].call(en[col[:file]]))
      jentries = ja_list(ja[col[:file]], col)
      by_key = jentries.each_with_object({}) { |j, h| h[j["en"].to_s] = j if j.is_a?(Hash) }
      seen = {}
      entries.each do |e|
        next unless e.is_a?(Hash)
        key = col[:key].call(e)
        next if seen[key] # identical duplicates share one translation
        seen[key] = true
        wanted = col[:fields].reject { |f| blank?(e[f]) }
        next if wanted.empty?
        j = by_key[key]
        if j.nil?
          items << { col: col[:name], key: key, status: :missing, fields: wanted, entry: e }
        elsif (miss = wanted.select { |f| blank?(j[f]) }).any?
          items << { col: col[:name], key: key, status: :partial, fields: miss, entry: e }
        elsif j["source_hash"] && j["source_hash"] != source_hash(e, col[:fields])
          items << { col: col[:name], key: key, status: :stale, fields: wanted, entry: e }
        end
      end
      (by_key.keys - seen.keys).each do |k|
        items << { col: col[:name], key: k, status: :orphan, fields: [] }
      end
    end
    items
  end

  def load_yaml(path)
    File.exist?(path) ? YAML.safe_load(File.read(path), permitted_classes: [Date, Time], aliases: true) : nil
  end

  def ja_path(file)
    File.join(DATA_DIR, LANG, "#{file}.yml")
  end

  def ja_header(file)
    <<~TXT
      # =============================================================================
      #  JAPANESE translations for _data/#{file}.yml
      # -----------------------------------------------------------------------------
      #  Only translated fields live here; everything else comes from the English file.
      #  `en:` is the English text this entry translates (must match exactly; if you
      #  change the English, re-run scripts/translate.rb or update `en:` by hand).
      #  Edit the Japanese freely. Leave `source_hash` alone: it records which English
      #  wording was translated so the script can tell when English changes.
      #  NOTE: scripts/translate.rb rewrites this file; comments below are not kept.
      # =============================================================================
    TXT
  end

  def ja_header_extra(file)
    return "" unless file == "profile"

    "#  Optional: add a line `name_local: 小池 ○○` (your name in kanji/kana) to show it\n" \
      "#  under your name on the Japanese home page.\n"
  end

  # Write a Japanese data file in a stable, readable format.
  def write_ja(file, data)
    FileUtils.mkdir_p(File.dirname(ja_path(file)))
    body = YAML.dump(data, line_width: -1).sub(/\A---\n/, "")
    File.write(ja_path(file), ja_header(file) + ja_header_extra(file) + "\n" + body)
  end

  # Put keys in a friendly order: en first, source_hash last.
  def ordered(entry, fields)
    out = {}
    out["en"] = entry["en"] if entry.key?("en")
    fields.each { |f| out[f] = entry[f] if entry.key?(f) }
    entry.each { |k, v| out[k] = v unless out.key?(k) || k == "source_hash" }
    out["source_hash"] = entry["source_hash"] if entry.key?("source_hash")
    out
  end

  def load_all
    files = %w[profile news publications projects experience]
    en = files.to_h { |f| [f, load_yaml(File.join(DATA_DIR, "#{f}.yml"))] }
    ja = files.to_h { |f| [f, load_yaml(File.join(DATA_DIR, LANG, "#{f}.yml"))] }
    [en, ja]
  end
end
