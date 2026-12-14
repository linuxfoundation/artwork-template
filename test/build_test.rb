# frozen_string_literal: true

require 'minitest/autorun'
require 'fileutils'
require 'tmpdir'
require 'jekyll'

module SiteBuilder
  ROOT = File.expand_path('..', __dir__)
  FIXTURE_PAGES = {
    'index.md' => 'index',
    'projects/demo/index.md' => 'logos',
    'tlf-member.md' => 'tlf-member'
  }.freeze

  private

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

  def prepare_site(src, custom_scss)
    FileUtils.mkdir_p(src)
    %w[_includes _layouts _sass assets _config.yml].each do |entry|
      target = File.join(ROOT, entry)
      FileUtils.cp_r(target, File.join(src, entry)) if File.exist?(target)
    end
    nm = File.join(ROOT, 'node_modules')
    FileUtils.ln_s(nm, File.join(src, 'node_modules')) if File.exist?(nm)
    write_fixtures(src, custom_scss)
  end

  def write_fixtures(src, custom_scss)
    FIXTURE_PAGES.each do |file, layout|
      write_file(File.join(src, file), "---\nlayout: #{layout}\ntitle: #{layout.capitalize}\n---\n")
    end
    write_file(File.join(src, 'projects/readme-demo/README.md'), "---\nlayout: logos\ntitle: Readme Demo\n---\n")
    write_file(File.join(src, 'projects/demo/primary/color/demo-primary-color.svg'),
               '<svg xmlns="http://www.w3.org/2000/svg"></svg>')
    write_file(File.join(src, 'projects/readme-demo/primary/color/readme-demo-primary-color.svg'),
               '<svg xmlns="http://www.w3.org/2000/svg"></svg>')
    write_file(File.join(src, '_sass/_custom.scss'), custom_scss) if custom_scss
  end

  def write_file(path, content)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, content)
  end

  def site_config(src, dest, config_overrides)
    Jekyll.configuration(
      'source' => src, 'destination' => dest, 'config' => File.join(src, '_config.yml'),
      'quiet' => true, 'repository' => 'linuxfoundation/artwork-template',
      'project_name' => 'Test "Quoted" Project', 'header_logo' => '/assets/img/logo.svg'
    ).merge(config_overrides)
  end
end

class BuildTest < Minitest::Test
  include SiteBuilder

  def test_default_accessible_colors_in_compiled_css
    css = build_site
    assert_includes css, '--primary-brand-color: #4a5568'
    assert_includes css, '--secondary-brand-color: #2d3748'
    assert_includes css, 'background-color:var(--primary-brand-color, #4a5568)'
  end

  def test_custom_styles_override_theme_defaults
    css = build_site({}, ":root { --primary-brand-color: #d93025; }\n")
    assert_includes css, '--primary-brand-color: #4a5568'
    assert_includes css, '--primary-brand-color: #d93025'
    assert_operator css.rindex('--primary-brand-color: #d93025'), :>,
                    css.rindex('--primary-brand-color: #4a5568')
  end

  def test_custom_styles_can_use_theme_variables
    css = build_site({}, %(@use "variables" as *;\n.custom-box { color: $primary-color; }\n))
    assert_includes css, '.custom-box{color:var(--primary-brand-color, #4a5568)}'
  end

  def test_image_urls_with_apostrophes_escape_cleanly
    css = build_site('header_image' => "/assets/img/team's-banner.png")
    assert_includes css, "url('/assets/img/team%27s-banner.png')"
  end

  def test_primer_css_and_custom_fonts_compile_into_main_css
    css = build_site('font_body' => 'CustomSans', 'font_heading' => 'CustomSans')
    assert_includes css, '--font-body: CustomSans'
    assert_includes css, '--font-heading: CustomSans'
    assert_includes css, '.octicon'
  end

  def test_logos_layout_renders_logo_tables
    build_site do |dest|
      html = File.read(File.join(dest, 'projects/demo/index.html'))
      assert_includes html, '<table class="logos-table">'
      assert_includes html, 'href="primary/color/demo-primary-color.svg"'
    end
  end

  def test_tlf_member_layout_respects_baseurl
    build_site('baseurl' => '/artwork-template') do |dest|
      html = File.read(File.join(dest, 'tlf-member.html'))
      assert_includes html, '<a href="/artwork-template/assets/tlf-member/'
      assert_includes html, 'src="/artwork-template/assets/tlf-member/'
      refute_match %r{(?:href|src)=["']/assets/tlf-member/}, html
    end
  end

  def test_html_layouts_escape_double_quotes_in_project_name
    build_site do |dest|
      FIXTURE_PAGES.each_key do |md|
        html = File.read(File.join(dest, md.sub(/\.md\z/, '.html')))
        assert_includes html, 'alt="Test &quot;Quoted&quot; Project Logo"'
        refute_includes html, 'alt="Test "Quoted"'
      end
      assert_includes File.read(File.join(dest, 'index.html')),
                      '<meta name="description" content="Test &quot;Quoted&quot; Project Artwork">'
    end
  end

  def test_openjs_footer_branch_renders_when_configured
    build_site('entity' => 'OpenJS') do |dest|
      index_html = File.read(File.join(dest, 'index.html'))
      assert_includes index_html, 'Copyright &copy; OpenJS Foundation. All rights reserved.'
      refute_includes index_html, 'The Linux Foundation&reg;'
    end
  end

  def test_readme_in_subdirectory_compiles_as_directory_index
    build_site do |dest|
      index_path = File.join(dest, 'projects/readme-demo/index.html')
      assert File.exist?(index_path), 'Expected README.md to compile to index.html'
      refute File.exist?(File.join(dest, 'projects/readme-demo/README.html'))
      assert_includes File.read(index_path), 'href="primary/color/readme-demo-primary-color.svg"'
    end
  end
end
