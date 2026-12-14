# frozen_string_literal: true

Gem::Specification.new do |spec|
  spec.name                  = 'artwork-template'
  spec.version               = '20261214'
  spec.authors               = ['John Mertic', 'Linux Foundation']
  spec.summary               = 'Jekyll theme for artwork'
  spec.homepage              = 'https://github.com/linuxfoundation/artwork-template'
  spec.license               = 'Apache-2.0'
  spec.required_ruby_version = '>= 3.1'

  spec.files                 = `git ls-files -z`.split("\x0").reject do |f|
    f.match(%r{^(test|spec|features|\.github)/|^(\..+|Rakefile|Gemfile(\.lock)?|index\.md)$})
  end

  spec.add_development_dependency 'minitest', '~> 5.27'
  spec.add_development_dependency 'rake', '~> 13.2'
  spec.add_runtime_dependency 'jekyll', '>= 4.4', '< 5.0'
  spec.add_runtime_dependency 'jekyll-readme-index', '~> 0.3'
  spec.add_runtime_dependency 'jekyll-sass-converter', '>= 3.0', '< 4.0'
end
