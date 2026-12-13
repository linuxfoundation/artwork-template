# frozen_string_literal: true

require 'minitest/autorun'
require 'liquid'
require 'jekyll'

class IncludesTest < Minitest::Test
  INCLUDES_DIR = File.expand_path('../_includes', __dir__)

  def render_include(template_name, context_data = {})
    template_path = File.join(INCLUDES_DIR, template_name)
    template = Liquid::Template.parse(File.read(template_path))
    template.render!(context_data).strip
  end

  def test_normalize_color_passes_through_valid_css_colors
    assert_equal '#1a73e8', render_include('normalize_color.html', 'include' => { 'color' => '#1a73e8' })
    assert_equal '#abc', render_include('normalize_color.html', 'include' => { 'color' => '#abc' })
    assert_equal 'rgb(10, 20, 30)',
                 render_include('normalize_color.html', 'include' => { 'color' => 'rgb(10, 20, 30)' })
    assert_equal 'rgba(74, 85, 104, 0.85)',
                 render_include('normalize_color.html', 'include' => { 'color' => 'rgba(74, 85, 104, 0.85)' })
    assert_equal 'rebeccapurple', render_include('normalize_color.html', 'include' => { 'color' => 'rebeccapurple' })
  end

  def test_normalize_color_wraps_bare_rgb_and_rgba_tuples
    assert_equal 'rgb(74, 85, 104)',
                 render_include('normalize_color.html', 'include' => { 'color' => '74, 85, 104' })
    assert_equal 'rgba(74, 85, 104, 0.85)',
                 render_include('normalize_color.html', 'include' => { 'color' => '74, 85, 104, 0.85' })
  end

  def test_normalize_color_strips_unbalanced_parentheses_and_quotes
    assert_equal '#4a5568', render_include('normalize_color.html', 'include' => { 'color' => '"#4a5568"' })
    assert_equal '#4a5568', render_include('normalize_color.html', 'include' => { 'color' => "'#4a5568'" })
  end

  def test_normalize_color_falls_back_on_blank_input
    assert_equal '#4a5568', render_include('normalize_color.html', 'include' => { 'color' => '' })
    assert_equal '#4a5568',
                 render_include('normalize_color.html', 'include' => { 'color' => '   ', 'fallback' => '#4a5568' })
  end

  def test_copyright_footer_renders_lf_projects
    html = render_include(
      'copyright_footer.html',
      'site' => { 'entity' => 'LF Projects', 'project_name' => 'TestProj' }
    )
    assert_includes html, 'Copyright &copy; TestProj a Series of LF Projects, LLC.'
    assert_includes html, 'https://lfprojects.org'
  end

  def test_copyright_footer_renders_lf_charities
    html = render_include(
      'copyright_footer.html',
      'site' => { 'entity' => 'LF Charities', 'project_name' => 'CharityProj' }
    )
    assert_includes html, 'Copyright LF Charities. All rights reserved.'
    assert_includes html, 'https://lf-charities.org/policies/'
  end

  def test_copyright_footer_renders_openjs_foundation
    html = render_include(
      'copyright_footer.html',
      'site' => { 'entity' => 'OpenJS', 'project_name' => 'NodeProj' }
    )
    assert_includes html, 'Copyright &copy; OpenJS Foundation. All rights reserved.'
    assert_includes html, 'https://trademark-policy.openjsf.org/'
  end

  def test_copyright_footer_defaults_to_linux_foundation
    html = render_include('copyright_footer.html', 'site' => { 'project_name' => 'DefaultProj' })
    assert_includes html, 'Copyright &copy; The Linux Foundation&reg;. All rights reserved.'
  end
end
