#!/usr/bin/env ruby
# frozen_string_literal: true

require "find"
require "open3"
require "pathname"
require "rbconfig"

module TapVerifier
  MAX_LINES = 500
  TEXT_EXTS = %w[.rb .md .yml .yaml .sh .json].freeze
  CODE_EXTS = %w[.rb .sh .yml .yaml].freeze
  SKIP_DIRS = %w[.git node_modules .scratch].freeze
  EMOJI_RE = /\p{Extended_Pictographic}/
  HTTP_URL_RE = %r{http://}i
  FORCE_KILL_RE = /\bSIGKILL\b|\b(?:p?kill)\b[^\n]*-9/
  DEPRECATED_OPT_RE = /Formula\[["'][^"']+["']\]\.opt_(?:bin|lib|libexec|include|prefix)\b/
  TOP_LEVEL_FORMULA_RE = %r{\AFormula/[^/]+\.rb\z}
  TOP_LEVEL_CASK_RE = %r{\ACasks/[^/]+\.rb\z}
  FORBIDDEN_PACKAGE_PATTERNS = [
    ["insecure http:// URL", HTTP_URL_RE],
    ["force kill SIGKILL / kill -9 / pkill -9", FORCE_KILL_RE],
    ["shell download command inside package", /\bsystem(?:\s*\(\s*|\s+)["'](?:curl|wget)\b/],
  ].freeze

  module_function

  def collect_files(root)
    files = []
    Pathname.new(root).find do |entry|
      rel = entry.relative_path_from(Pathname.new(root)).to_s
      if entry.directory?
        Find.prune if SKIP_DIRS.include?(entry.basename.to_s)
        next
      end
      files << [rel, entry]
    end
    files.sort_by(&:first)
  end

  def check_ruby_syntax(rel, abs_path, errors)
    _out, err, status = Open3.capture3(RbConfig.ruby, "-c", abs_path.to_s)
    return if status.success?

    errors << "#{rel}: Ruby syntax error: #{err.strip}"
  end

  def check_common_package(rel, content, errors)
    errors << "#{rel}: missing desc" unless content.match?(/^\s*desc\s+"[^"]+"/)
    errors << "#{rel}: missing HTTPS homepage" unless content.match?(/^\s*homepage\s+"https:\/\/[^"]+"/)
    errors << "#{rel}: missing HTTPS url" unless content.match?(/^\s*url\s+"https:\/\/[^"]+"/)
    errors << "#{rel}: missing 64-hex sha256" unless content.match?(/^\s*sha256\s+"[a-f0-9]{64}"/)

    FORBIDDEN_PACKAGE_PATTERNS.each do |label, pattern|
      errors << "#{rel}: forbidden pattern (#{label})" if content.match?(pattern)
    end
  end

  def check_formula(rel, content, errors)
    check_common_package(rel, content, errors)
    errors << "#{rel}: missing license" unless content.match?(/^\s*license\s+/)
    errors << "#{rel}: missing test do block" unless content.match?(/^\s*test\s+do\b/)
    return unless content.match?(DEPRECATED_OPT_RE)

    errors << "#{rel}: forbidden pattern (deprecated Formula[...].opt_* helper; use formula_opt_*)"
  end

  def check_cask(rel, content, errors)
    check_common_package(rel, content, errors)
    errors << "#{rel}: missing version" unless content.match?(/^\s*version\s+/)
    errors << "#{rel}: missing name" unless content.match?(/^\s*name\s+/)
  end

  def check_text_hygiene(rel, content, ext, errors)
    errors << "#{rel}: CRLF/CR line endings are forbidden (use LF)" if content.include?("\r")

    normalized = content.end_with?("\n") ? content.delete_suffix("\n") : content
    lines = normalized.empty? ? [] : normalized.split("\n", -1)
    if CODE_EXTS.include?(ext) && lines.length > MAX_LINES
      errors << "#{rel}: line count #{lines.length} exceeds limit #{MAX_LINES}"
    end

    lines.each_with_index do |line, idx|
      match = EMOJI_RE.match(line)
      next unless match

      cp = match[0].ord.to_s(16).upcase
      errors << "#{rel}:#{idx + 1}: pictographic emoji is forbidden (U+#{cp})"
    end
  end

  def run_brew_style(root, package_files, errors)
    return if package_files.empty?

    brew_bin = ENV.fetch("PATH", "").split(File::PATH_SEPARATOR)
      .map { |dir| File.join(dir, "brew") }
      .find { |candidate| File.executable?(candidate) && !File.directory?(candidate) }
    return unless brew_bin

    abs_paths = package_files.map { |rel| File.join(root, rel) }
    out, err, status = Open3.capture3(brew_bin, "style", *abs_paths)
    return if status.success?

    detail = [out.strip, err.strip].reject(&:empty?).join("\n")
    errors << "brew style failed:\n#{detail}"
  end

  def verify(root, run_brew: true)
    errors = []
    files = collect_files(root)
    formula_files = files.select { |rel, _| rel.match?(TOP_LEVEL_FORMULA_RE) }
    cask_files = files.select { |rel, _| rel.match?(TOP_LEVEL_CASK_RE) }

    files.each do |rel, _|
      next unless (rel.start_with?("Formula/") || rel.start_with?("Casks/")) && rel.end_with?(".rb")
      next if rel.match?(TOP_LEVEL_FORMULA_RE) || rel.match?(TOP_LEVEL_CASK_RE)

      errors << "#{rel}: nested package file is forbidden (place directly under top-level Formula/ or Casks/)"
    end

    if formula_files.empty? && cask_files.empty?
      errors << "tap contains no Formula/*.rb or Casks/*.rb files"
    end

    files.each do |rel, abs_path|
      ext = abs_path.extname
      next unless TEXT_EXTS.include?(ext)

      content = File.read(abs_path, encoding: "UTF-8")
      check_text_hygiene(rel, content, ext, errors)
      check_ruby_syntax(rel, abs_path, errors) if ext == ".rb"
      check_formula(rel, content, errors) if rel.match?(TOP_LEVEL_FORMULA_RE)
      check_cask(rel, content, errors) if rel.match?(TOP_LEVEL_CASK_RE)
      if rel.start_with?("scripts/") && rel != "scripts/verify.rb" && content.match?(FORCE_KILL_RE)
        errors << "#{rel}: forbidden pattern (force kill SIGKILL / kill -9 / pkill -9)"
      end
    end

    if run_brew
      package_rels = (formula_files + cask_files).map(&:first)
      run_brew_style(root, package_rels, errors)
    end

    errors
  end
end

if $PROGRAM_NAME == __FILE__
  run_brew = !ARGV.include?("--no-brew")
  root = File.expand_path("..", __dir__)
  errors = TapVerifier.verify(root, run_brew: run_brew)
  if errors.empty?
    puts "[OK] All Homebrew tap guardrails passed"
  else
    errors.each { |err| warn "[FAIL] #{err}" }
    exit 1
  end
end
