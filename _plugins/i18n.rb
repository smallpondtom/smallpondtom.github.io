# frozen_string_literal: true
#
# Small helpers for the Japanese version of the site.
#
# 1. A Liquid filter that writes dates in Japanese:
#      {{ "Aug 2021 – Present" | localize_date: "ja" }}  ->  "2021年8月 – 現在"
#    English input is returned unchanged for lang "en".
#
# 2. A reminder printed during `jekyll serve` / `jekyll build` when some English
#    content has no Japanese translation yet (the site still works: it falls back
#    to English). Run `bundle exec ruby scripts/translate.rb --check` for details.

require_relative "../scripts/i18n_common"

module I18nFilters
  MONTHS = %w[Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec].freeze

  def localize_date(input, lang = "en")
    return input if input.nil? || lang.to_s != "ja"

    s = input.to_s.dup
    s.gsub!(/\b(#{MONTHS.join('|')})[a-z]*\.?\s+(\d{4})\b/) { "#{Regexp.last_match(2)}年#{MONTHS.index(Regexp.last_match(1)[0, 3]) + 1}月" }
    s.gsub!(/\b[Pp]resent\b/, "現在")
    s
  end
end
Liquid::Template.register_filter(I18nFilters)

Jekyll::Hooks.register :site, :post_read do |site|
  data = site.data
  en = %w[profile news publications projects experience].to_h { |f| [f, data[f]] }
  ja = %w[profile news publications projects experience].to_h { |f| [f, (data[I18nCommon::LANG] || {})[f]] }
  items = I18nCommon.status(en, ja)
  todo = items.count { |i| %i[missing partial].include?(i[:status]) }
  stale = items.count { |i| i[:status] == :stale }
  next if todo.zero? && stale.zero?

  msg = []
  msg << "#{todo} item(s) not translated yet" if todo.positive?
  msg << "#{stale} item(s) changed in English since translation" if stale.positive?
  Jekyll.logger.warn "Japanese:", "#{msg.join(', ')} (shown in English for now)."
  Jekyll.logger.warn "", "Run `bundle exec ruby scripts/translate.rb --check` for details."
end
