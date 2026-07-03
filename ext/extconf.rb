# frozen_string_literal: true

require "mkmf"

if ENV["MAINTAINER_MODE"]
  $stderr.puts "Maintainer mode enabled."
  $CFLAGS << " -Wall -g3 -DDEBUG -pedantic"
  $LDFLAGS << " -g3"
end

if enable_config("windows-cross")
  $LDFLAGS << " -static-libgcc"
  dir_config("dm")
end

bundled_dm_home = File.expand_path("../dm_home", __dir__)
explicit_dm_config = ENV["DM_HOME"] ||
  with_config("dm-dir") ||
  with_config("dm-include") ||
  with_config("dm-lib")

if ENV["DM_HOME"]
  dm_home = File.expand_path(ENV["DM_HOME"])
  incdir = File.join(dm_home, "include")
  libdir = File.join(dm_home, "bin")
  dir_config("dm", incdir, libdir)
elsif explicit_dm_config
  incdir, libdir = dir_config("dm")
elsif File.directory?(bundled_dm_home)
  unless /linux/ =~ RbConfig::CONFIG["host_os"] &&
      /x86_64|amd64/ =~ RbConfig::CONFIG["host_cpu"]
    abort "The bundled DM client supports Linux x86_64 only; set DM_HOME to a compatible DM client"
  end

  incdir = File.join(bundled_dm_home, "include")
  libdir = File.join(bundled_dm_home, "bin")
  dir_config("dm", incdir, libdir)
else
  incdir, libdir = dir_config("dm")
end

dlldir = libdir

# RubyGems and Bundler build extensions inside the installed gem or persistent
# Git checkout, so this rpath remains valid after installation.
if dlldir && !(/mswin|mingw/ =~ RUBY_PLATFORM)
  append_ldflags "-Wl,-rpath,#{dlldir.quote}"
  dependencies_dir = File.join(dlldir, "dependencies")
  append_ldflags "-Wl,-rpath,#{dependencies_dir.quote}" if File.directory?(dependencies_dir)
end

$libs = append_library($libs, "ws2_32") if /mswin/ =~ RUBY_PLATFORM
$stderr.puts "Using dpi from #{dlldir}"

File.write("dm_lib_path.rb", <<~RUBY)
  module Dm
    DM_LIB_PATH = #{dlldir.inspect}
  end
RUBY
$INSTALLFILES = {
  "./dm_lib_path.rb" => "$(RUBYLIBDIR)/dm/"
}

append_cppflags("-D__EXTENSIONS__") if RUBY_VERSION >= "2.3.0" && /solaris/ =~ RUBY_PLATFORM

begin
  find_header("DPI.h") or abort "Can't find the DPI.h header"
  find_header("DPIext.h") or abort "Can't find the DPIext.h header"
  find_header("DPItypes.h") or abort "Can't find the DPItypes.h header"

  abort "Can't find the DM library (dmdpi)" unless
    have_library("dmdpi", "dpi_login") ||
    have_library("libdmdpi", "dpi_login")
rescue SystemExit
  $stderr.puts <<~MESSAGE
    *****************************************************************************

    Unable to find the DM client library.

    Set DM_HOME or provide the include and library paths manually:
      gem install dmRuby -- --with-dm-include=/path/to/include --with-dm-lib=/path/to/bin
  MESSAGE
  raise
end

if /mingw/ =~ RUBY_PLATFORM && RbConfig::MAKEFILE_CONFIG["CC"] =~ /gcc/
  checking_for "workaround gcc version with link issue" do
    `#{RbConfig::MAKEFILE_CONFIG['CC']} --version`.chomp =~ /\s(\d+)\.\d+\.\d+(\s|$)/ &&
      Regexp.last_match(1).to_i >= 6 &&
      have_library(":dmdpi.lib")
  end
end

have_func("timegm")
have_func("rb_gc_adjust_memory_usage")
have_func("rb_gc_mark_movable")
have_func("rb_io_wait")
have_func("rb_io_descriptor")
have_header("unistd.h")
have_header("inttypes.h")
have_header("ruby/fiber/scheduler.h") if RUBY_PLATFORM =~ /mingw|mswin/
checking_for "C99 variable length arrays" do
  $defs.push("-DHAVE_VARIABLE_LENGTH_ARRAYS") if try_compile("void test_vla(int l){ int vla[l]; }")
end

create_header
create_makefile("dm/dm_ext")
