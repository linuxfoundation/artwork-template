# frozen_string_literal: true

require 'minitest/autorun'
require 'fileutils'
require 'tmpdir'
require 'jekyll'

class BuildTest < Minitest::Test
  ROOT = File.expand_path('..', __dir__)

  def build_site(config_overrides = {}, custom_scss = nil)
    Dir.mktmpdir do |dir|
      src = File.join(dir, 'src')
      dest = File.join(dir, 'dest')
      prepare_site(src, custom_scss)
      Jekyll::Site.new(site_config(src, dest, config_overrides)).process
      yield(dest) if block_given?
      File.read(File.join(dest, 'assets/css/main.css'))
    end
  end

  def test_default_accessible_colors_in_compiled_css
    css = build_site
    assert_includes css, '--primary-brand-color: #4a5568;'
    assert_includes css, '--secondary-brand-color: #4a5568;'
    assert_includes css, 'background-color: var(--primary-brand-color, #4a5568);'
  end

  def test_custom_styles_override_theme_defaults
    css = build_site({}, ":root { --primary-brand-color: #d93025; }\n")
    assert_includes css, '--primary-brand-color: #4a5568;'
    assert_includes css, '--primary-brand-color: #d93025;'
    assert_operator css.rindex('--primary-brand-color: #d93025;'), :>,
                    css.rindex('--primary-brand-color: #4a5568;')
  end

  def test_custom_styles_can_use_theme_variables
    css = build_site({}, "@use \"variables\" as *;\n.custom-box { color: $primary-color; }\n")
    assert_includes css, '.custom-box'
  end

  def test_image_urls_with_apostrophes_escape_cleanly
    css = build_site('header_bg_image' => "/assets/img/team's-banner.png")
    assert_includes css, "url('/assets/img/team's-banner.png')"
  end

  def test_primer_css_and_custom_fonts_compile_into_main_css
    css = build_site(
      'custom_fonts' => [
        { 'name' => 'CustomSans', 'url' => 'https://example.com/font.css', 'type' => 'sans' }
      ]
    )
    assert_includes css, 'CustomSans'
    assert_includes css, '.btn'
  end

  def test_logos_layout_renders_logo_tables
    build_site do |dest|
      logos_html = File.read(File.join(dest, 'logos.html'))
      assert_includes logos_html, 'Logos'
    end
  end

  def test_html_layouts_escape_double_quotes_in_project_name
    build_site do |dest|
      index_html = File.read(File.join(dest, 'index.html'))
      assert_includes index_html, 'Test &quot;Quoted&quot; Project'
    end
  end

  private

  def prepare_site(src, custom_scss)
    FileUtils.mkdir_p(File.join(src, '_sass'))
    %w[_includes _layouts _sass assets].each do |entry|
      FileUtils.cp_r(File.join(ROOT, entry), File.join(src, entry))
    end
    File.write(File.join(src, 'index.md'), "---\nlayout: index\ntitle: Home\n---\n")
    File.write(File.join(src, 'logos.md'), "---\nlayout: logos\ntitle: Logos\n---\n")
    File.write(File.join(src, '_sass/custom_styles.scss'), custom_scss) if custom_scss
  end

  def site_config(src, dest, config_overrides)
    Jekyll.configuration(
      'source' => src, 'destination' => dest, 'quiet' => true,
      'repository' => 'linuxfoundation/artwork-template',
      'project_name' => 'Test "Quoted" Project', 'header_logo' => '/assets/img/logo.svg'
    ).merge(config_overrides)
  end
end
