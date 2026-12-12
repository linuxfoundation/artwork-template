# frozen_string_literal: true

require 'minitest/autorun'
require 'jekyll'
require 'tmpdir'
require 'fileutils'

class BuildTest < Minitest::Test
  ROOT = File.expand_path('..', __dir__)

  def build_site(config_overrides = {}, custom_scss = nil)
    Dir.mktmpdir do |tmpdir|
      src = File.join(tmpdir, 'src')
      dest = File.join(tmpdir, 'dest')
      prepare_source(src)
      File.write(File.join(src, '_sass', '_custom.scss'), custom_scss) if custom_scss
      Jekyll::Site.new(site_config(src, dest, config_overrides)).process
      yield dest
    end
  end

  def test_default_accessible_colors_in_compiled_css
    build_site do |dest|
      css = File.read(File.join(dest, 'assets', 'css', 'main.css'))
      assert_includes css, '--primary-brand-color: #4a5568;'
      assert_includes css, '--secondary-brand-color: #4a5568;'
      refute_includes css, '#cccccc'
    end
  end

  def test_custom_styles_override_theme_defaults
    build_site({}, ':root { --primary-brand-color: red; }') do |dest|
      css = File.read(File.join(dest, 'assets', 'css', 'main.css'))
      default_color = css.index('--primary-brand-color: #4a5568;')
      custom_color = css.index('--primary-brand-color: red;')

      refute_nil default_color
      refute_nil custom_color
      assert_operator default_color, :<, custom_color
    end
  end

  def test_custom_styles_can_use_theme_variables
    build_site({}, '@use "variables" as *; .custom { color: $primary-color; }') do |dest|
      css = File.read(File.join(dest, 'assets', 'css', 'main.css'))
      assert_match(/\.custom\s*\{\s*color:\s*var\(--primary-brand-color,\s*#4a5568\);/, css)
    end
  end

  def test_image_urls_with_apostrophes_escape_cleanly
    build_site(
      'header_image' => "/assets/img/project's-header.png",
      'section_image' => "/assets/img/section's-bg.png"
    ) do |dest|
      css = File.read(File.join(dest, 'assets', 'css', 'main.css'))
      refute_includes css, 'unquote('
      assert_includes css, "url('/assets/img/project%27s-header.png')"
      assert_includes css, "url('/assets/img/section%27s-bg.png')"
    end
  end

  def test_functional_colors_compile_into_css_variables
    build_site('theme_color_1' => 'rgba(26, 115, 232, 0.9)') do |dest|
      css = File.read(File.join(dest, 'assets', 'css', 'main.css'))
      assert_includes css, '--primary-brand-color: rgba(26, 115, 232, 0.9);'
    end
  end

  def test_primer_css_and_custom_fonts_compile_into_main_css
    build_site(
      'font_body' => "'Inter', sans-serif",
      'font_heading' => "'Space Grotesk', sans-serif"
    ) do |dest|
      css = File.read(File.join(dest, 'assets', 'css', 'main.css'))
      assert_includes css, "--font-body: 'Inter', sans-serif;"
      assert_includes css, "--font-heading: 'Space Grotesk', sans-serif;"
      assert_includes css, '.container-lg'
      assert_includes css, '.text-center'
    end
  end

  def test_logos_layout_renders_logo_tables
    build_site do |dest|
      logos_html = File.read(File.join(dest, 'logos.html'))
      assert_includes logos_html, 'Horizontal'
      assert_includes logos_html, '<table class="logos-table">'
      assert_includes logos_html, '<th scope="col">PNG</th>'
      assert_includes logos_html, '<th scope="col">SVG</th>'
    end
  end

  def test_html_layouts_escape_double_quotes_in_project_name
    build_site do |dest|
      index_html = File.read(File.join(dest, 'index.html'))
      logos_html = File.read(File.join(dest, 'logos.html'))

      assert_includes index_html, 'alt="Test &quot;Quoted&quot; Project Logo"'
      assert_includes index_html, 'content="Test &quot;Quoted&quot; Project Artwork"'
      assert_includes logos_html, 'alt="Test &quot;Quoted&quot; Project Logo"'
    end
  end

  private

  def prepare_source(src)
    FileUtils.mkdir_p(src)
    %w[_includes _layouts _sass assets].each do |dir|
      FileUtils.cp_r(File.join(ROOT, dir), File.join(src, dir))
    end
    File.write(File.join(src, 'index.md'), "---\nlayout: index\ntitle: Home\n---\n")
    File.write(File.join(src, 'logos.md'), "---\nlayout: logos\ntitle: Logos\n---\n")
  end

  def site_config(src, dest, config_overrides)
    Jekyll.configuration(
      'source' => src,
      'destination' => dest,
      'quiet' => true,
      'repository' => 'linuxfoundation/artwork-template',
      'project_name' => 'Test "Quoted" Project',
      'header_logo' => '/assets/img/logo.svg'
    ).merge(config_overrides)
  end
end
