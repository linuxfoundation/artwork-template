# frozen_string_literal: true

Gem::Specification.new do |spec|
  spec.name          = "artwork-template"
  spec.version       = "20261204"
  spec.authors       = ["John Mertic"]
  spec.summary       = "Jekyll theme for artwork"
  spec.homepage      = "https://github.com/linuxfoundation/artwork-template"
  spec.license       = "Apache-2.0"

  spec.files         = `git ls-files -z`.split("\x0").select do |f|
    f.match(%r!^(assets|_data|_layouts|_includes|_sass|LICENSE|README)!i)
  end

  spec.add_runtime_dependency "jekyll", ">= 3.9", "< 5.0"
end
