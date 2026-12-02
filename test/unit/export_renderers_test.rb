require File.expand_path("../../test_helper", __FILE__)

class ExportRenderersTest < ActiveSupport::TestCase
  def test_xls_escapes_xml_and_keeps_unicode
    xml = TestCaseManagement::Export::Xls.generate('Title', ['A & B'], [['<tag>', 'テスト']])
    assert_match %r{\A<\?xml}, xml
    assert_includes xml, 'A &amp; B'
    assert_includes xml, '&lt;tag&gt;'
    assert_includes xml, 'テスト'
    assert_includes xml, 'ss:StyleID="header"'
  end

  def test_rtf_escapes_control_characters
    rtf = TestCaseManagement::Export::Rtf.generate('Title', ['A\\B'], [['{x}', "line1\nline2"]])
    assert_match %r{\A\{\\rtf1}, rtf
    assert_includes rtf, 'A\\\\B'
    assert_includes rtf, '\\{x\\}'
    assert_includes rtf, 'line1\\line line2'
    assert rtf.end_with?('}')
  end

  def test_rtf_encodes_non_ascii_as_unicode_escapes
    rtf = TestCaseManagement::Export::Rtf.generate('Title', ['テスト'], [])
    # テ = U+30C6 (12486), so the RTF escape is \u12486?
    assert_includes rtf, '\\u12486?'
  end

end
