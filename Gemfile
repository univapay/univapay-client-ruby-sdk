source 'https://rubygems.org'

group :test do
  # Test framework
  gem 'rake'
  gem 'rack'
  gem 'rack-test'

  ruby_version = Gem::Version.new(RUBY_VERSION)

  # PATCHED (saved customization): extend the Rails matrix to 8.x on Ruby >= 3.2.
  #
  # json 3.0 removed the `quirks_mode:` keyword that ActiveSupport still passed, so
  # activesupport < 8 combined with json >= 3 raises
  # `ArgumentError: unknown keyword: quirks_mode` from every request-body `to_json`
  # (activesupport 7.2.3.2 calls it in active_support/json/encoding.rb; 8.1.3.1 does not).
  # Gemfile.lock is gitignored, so a fresh resolve picks json 3.x and 28 tests fail.
  #
  # The fix is to move activesupport forward, not to hold json back — json 3.x is fine.
  # Rails 8 requires Ruby >= 3.2 and this gem supports Ruby >= 2.6, so the older branches
  # keep their Rails version and have to bound json instead.
  #
  # Rails version based on Ruby version
  if ruby_version < Gem::Version.new('3.0')
    gem 'rails', '~> 6.1'
    gem 'json', '< 3'
  elsif ruby_version < Gem::Version.new('3.2')
    gem 'rails', '~> 7.0'
    gem 'json', '< 3'
  else
    gem 'rails', '~> 8.0'
  end

  # Sinatra version
  gem 'sinatra', '~> 3.0'

  # Hanami framework based on Ruby version
  if ruby_version < Gem::Version.new('3.0')
    gem 'hanami', '~> 1.3'
    gem 'hanami-controller', '~> 1.3'
    gem 'hanami-router', '~> 1.3'
  else
    gem 'hanami', '~> 2.0'
    gem 'hanami-controller', '~> 2.0'
    gem 'hanami-router', '~> 2.0'
  end

  gem 'tzinfo'
end

gemspec
