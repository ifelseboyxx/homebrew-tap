#!/usr/bin/env ruby
# frozen_string_literal: true

require "fileutils"
require "tmpdir"

require_relative "../scripts/verify"

module VerifyTests
  VALID_FORMULA = <<~RUBY
    class SampleTool < Formula
      desc "Sample zero-network CLI tool"
      homepage "https://github.com/ifelseboyxx/sample-tool"
      url "https://github.com/ifelseboyxx/sample-tool/releases/download/v1.0.0/sample-tool.mjs",
          using: :nounzip
      sha256 "#{"a" * 64}"
      license "MIT"

      depends_on "node"

      def install
        libexec.install "sample-tool.mjs" => "cli.mjs"
        (bin/"sample-tool").write <<~EOS
          #!/bin/sh
          exec "\#{formula_opt_bin("node")}/node" "\#{libexec}/cli.mjs" "$@"
        EOS
      end

      test do
        assert_match "sample-tool", shell_output("\#{bin}/sample-tool --version")
      end
    end
  RUBY

  VALID_CASK = <<~RUBY
    cask "sample-app" do
      version "1.0.0"
      sha256 "#{"b" * 64}"

      url "https://github.com/ifelseboyxx/sample-app/releases/download/v\#{version}/SampleApp.dmg"
      name "Sample App"
      desc "Sample desktop companion app"
      homepage "https://github.com/ifelseboyxx/sample-app"

      app "SampleApp.app"
    end
  RUBY

  DEFAULT_README = "# Sample Tap\n\nClean LF readme without emoji.\n"

  module_function

  def assert(condition, message)
    raise "Assertion failed: #{message}" unless condition
  end

  def with_fixture_tap(formula_content: VALID_FORMULA, cask_content: nil, readme_content: DEFAULT_README, extra_files: {})
    Dir.mktmpdir("homebrew-tap-test-") do |dir|
      unless formula_content.nil?
        FileUtils.mkdir_p(File.join(dir, "Formula"))
        File.write(File.join(dir, "Formula", "sample-tool.rb"), formula_content)
      end
      unless cask_content.nil?
        FileUtils.mkdir_p(File.join(dir, "Casks"))
        File.write(File.join(dir, "Casks", "sample-app.rb"), cask_content)
      end
      File.write(File.join(dir, "README.md"), readme_content) unless readme_content.nil?
      extra_files.each do |rel, content|
        target = File.join(dir, rel)
        FileUtils.mkdir_p(File.dirname(target))
        File.write(target, content)
      end
      yield dir
    end
  end

  def assert_refuses(expected_fragment, label, **fixture_opts)
    with_fixture_tap(**fixture_opts) do |dir|
      errors = TapVerifier.verify(dir, run_brew: false)
      assert(errors.any? { |e| e.include?(expected_fragment) }, "expected #{label} to fail, got: #{errors.inspect}")
    end
  end

  def run_all
    passed = 0

    # Positive control: clean fixture tap with formula, cask, and LF README passes.
    with_fixture_tap(cask_content: VALID_CASK) do |dir|
      errors = TapVerifier.verify(dir, run_brew: false)
      assert(errors.empty?, "expected valid fixture tap to pass, got: #{errors.inspect}")
      passed += 1
    end

    assert_refuses("http://", "http:// URL", formula_content: VALID_FORMULA.sub("https://github.com/ifelseboyxx/sample-tool/releases", "http://example.com/releases"))
    passed += 1

    assert_refuses("sha256", "missing sha256", formula_content: VALID_FORMULA.lines.reject { |l| l.include?("sha256") }.join)
    passed += 1

    assert_refuses("deprecated", "deprecated opt_bin", formula_content: VALID_FORMULA.sub('formula_opt_bin("node")', 'Formula["node"].opt_bin'))
    passed += 1

    assert_refuses("64-hex sha256", ":no_check cask sha256", cask_content: VALID_CASK.sub("\"#{ "b" * 64 }\"", ":no_check"))
    passed += 1

    assert_refuses("force kill", "kill -9 in cask", cask_content: VALID_CASK.sub('app "SampleApp.app"', "app \"SampleApp.app\"\n  # kill -9"))
    passed += 1

    assert_refuses("emoji", "emoji in README", readme_content: "Hello \u{1F680}\n")
    passed += 1

    assert_refuses("CRLF", "CRLF in README", readme_content: "line1\r\nline2\r\n")
    passed += 1

    assert_refuses("CR", "bare CR in README", readme_content: "line1\rline2\r")
    passed += 1

    # Positive control + refusal: 500-line boundary includes trailing blank lines.
    with_fixture_tap(extra_files: { "scripts/boundary.rb" => "# ok\n" * 500 }) do |dir|
      errors = TapVerifier.verify(dir, run_brew: false)
      assert(errors.empty?, "expected 500-line script to pass, got: #{errors.inspect}")
      passed += 1
    end

    assert_refuses("exceeds limit 500", "trailing blank lines >500", extra_files: { "scripts/trailing.rb" => ("# ok\n" * 499) + ("\n" * 5) })
    passed += 1

    %w[curl wget].each do |tool|
      bad_formula = VALID_FORMULA.sub('libexec.install "sample-tool.mjs" => "cli.mjs"', "system(\"#{tool}\", \"https://example.com\")")
      assert_refuses("shell download command", "system(\"#{tool}\", ...)", formula_content: bad_formula)
      passed += 1
    end

    assert_refuses("top-level", "nested formula", extra_files: { "Formula/nested/extra.rb" => VALID_FORMULA })
    passed += 1

    assert_refuses("top-level", "nested cask", extra_files: { "Casks/nested/extra.rb" => VALID_CASK })
    passed += 1

    assert_refuses("no Formula", "empty tap", formula_content: nil, cask_content: nil)
    passed += 1

    # Real repository verification passes.
    repo_root = File.expand_path("..", __dir__)
    repo_errors = TapVerifier.verify(repo_root, run_brew: false)
    assert(repo_errors.empty?, "expected repository tap to pass, got: #{repo_errors.inspect}")
    passed += 1

    puts "[OK] verify_test.rb passed (#{passed} assertions)"
  end
end

VerifyTests.run_all if $PROGRAM_NAME == __FILE__
