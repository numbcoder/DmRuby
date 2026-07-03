# frozen_string_literal: true

require "rubygems"
require "minitest/autorun"

class DmRubyPackageTest < Minitest::Test
  def specification
    @specification ||= Gem::Specification.load(File.expand_path("../dm.gemspec", __dir__))
  end

  def test_package_contains_native_sources_and_bundled_client
    expected_files = [
      "ext/extconf.rb",
      "dm_home/include/DPI.h",
      "dm_home/bin/libdmdpi.so",
      "dm_home/bin/dependencies/libssl.so",
      "dm_home/bin/dependencies/libcrypto.so"
    ]

    expected_files.each { |file| assert_includes specification.files, file }
  end

  def test_native_extension_is_declared
    assert_equal ["ext/extconf.rb"], specification.extensions
    assert_includes specification.require_paths, "lib"
  end
end
