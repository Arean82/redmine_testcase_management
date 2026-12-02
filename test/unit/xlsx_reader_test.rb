require File.expand_path("../../test_helper", __FILE__)

class XlsxReaderTest < ActiveSupport::TestCase
  SHEET = <<~XML
    <?xml version="1.0" encoding="UTF-8"?>
    <worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
      <sheetData>
        <row r="1">
          <c r="A1" t="s"><v>0</v></c>
          <c r="B1" t="s"><v>1</v></c>
        </row>
        <row r="2">
          <c r="A2" t="inlineStr"><is><t>Login works</t></is></c>
          <c r="B2"><v>42.0</v></c>
        </row>
        <row r="3">
          <c r="C3" t="str"><v>sparse</v></c>
        </row>
      </sheetData>
    </worksheet>
  XML

  SHARED_STRINGS = <<~XML
    <?xml version="1.0" encoding="UTF-8"?>
    <sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
      <si><t>Name</t></si>
      <si><t>Count</t></si>
    </sst>
  XML

  def test_reads_shared_strings_inline_strings_and_numbers
    path = build_xlsx
    rows = TestCaseManagement::XlsxReader.new(path).rows

    assert_equal ['Name', 'Count'], rows[0]
    assert_equal ['Login works', '42'], rows[1]
    assert_equal [nil, nil, 'sparse'], rows[2]
  ensure
    File.delete(path) if path && File.exist?(path)
  end

  def test_import_reads_rows_from_xlsx
    path = build_xlsx
    import = TestCaseImport.new
    # The import framework stores uploads in tmp/imports under a hex filename.
    import.filename = SecureRandom.hex(8)
    stub_target = Rails.root.join('tmp', 'imports', import.filename)
    FileUtils.mkdir_p(stub_target.dirname)
    FileUtils.cp(path, stub_target)

    rows = []
    import.read_rows { |row| rows << row }
    assert_equal ['Name', 'Count'], rows.first
  ensure
    File.delete(path) if path && File.exist?(path)
    File.delete(stub_target) if stub_target && File.exist?(stub_target)
  end

  private

  def build_xlsx
    path = Rails.root.join('tmp', "xlsx_reader_test_#{SecureRandom.hex(4)}.xlsx").to_s
    buffer = Zip::OutputStream.write_buffer do |zip|
      zip.put_next_entry('xl/worksheets/sheet1.xml')
      zip.write(SHEET)
      zip.put_next_entry('xl/sharedStrings.xml')
      zip.write(SHARED_STRINGS)
    end
    File.binwrite(path, buffer.string)
    path
  end
end
