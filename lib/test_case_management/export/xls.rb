module TestCaseManagement
  module Export
    # SpreadsheetML 2003 renderer: produces an .xls file that Excel, LibreOffice
    # and Numbers all open, without adding a spreadsheet gem dependency.
    class Xls
      MAX_CELL_LENGTH = 32_767

      class << self
        def generate(_title, headers, rows)
          xml = +'<?xml version="1.0" encoding="UTF-8"?>'
          xml << '<?mso-application progid="Excel.Sheet"?>'
          xml << '<Workbook xmlns="urn:schemas-microsoft-com:office:spreadsheet"'
          xml << ' xmlns:ss="urn:schemas-microsoft-com:office:spreadsheet">'
          xml << '<Styles><Style ss:ID="header"><Font ss:Bold="1"/>'
          xml << '<Interior ss:Color="#EEEEEE" ss:Pattern="Solid"/></Style></Styles>'
          xml << '<Worksheet ss:Name="Export"><Table>'
          append_row(xml, headers, 'header')
          rows.each { |row| append_row(xml, row, nil) }
          xml << '</Table></Worksheet></Workbook>'
          xml
        end

        private

        def append_row(xml, values, style)
          xml << '<Row>'
          values.each do |value|
            cell_style = style ? ' ss:StyleID="header"' : ''
            xml << "<Cell#{cell_style}><Data ss:Type=\"String\">#{escape(value)}</Data></Cell>"
          end
          xml << '</Row>'
        end

        def escape(value)
          text = value.to_s[0, MAX_CELL_LENGTH]
          # Strip characters that are not allowed in XML 1.0.
          text = text.gsub(/[^\u0009\u000A\u000D\u0020-\uD7FF\uE000-\uFFFD]/, '')
          text.gsub('&', '&amp;').gsub('<', '&lt;').gsub('>', '&gt;')
        end
      end
    end
  end
end
