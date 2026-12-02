module TestCaseManagement
  # Minimal XLSX reader: extracts the first worksheet of an .xlsx file as an
  # array of string cells, which is exactly what Redmine's import framework
  # expects from a CSV row. Uses rubyzip (already part of Redmine's bundle) and
  # Nokogiri, so no additional dependency is required.
  class XlsxReader
    SHEET_PATH = 'xl/worksheets/sheet1.xml'.freeze
    SHARED_STRINGS_PATH = 'xl/sharedStrings.xml'.freeze

    def initialize(path)
      @path = path
    end

    def each_row
      return enum_for(:each_row) unless block_given?

      rows.each { |row| yield row }
    end

    def rows
      @rows ||= parse_rows
    end

    private

    def parse_rows
      sheet = Nokogiri::XML(read_entry(SHEET_PATH))
      sheet.remove_namespaces!
      shared_strings = parse_shared_strings

      sheet.xpath('//sheetData/row').map do |row_node|
        cells = {}
        row_node.xpath('./c').each do |cell|
          index = column_index(cell['r'])
          next if index.nil?

          cells[index] = cell_value(cell, shared_strings)
        end
        next [] if cells.empty?

        last = cells.keys.max
        Array.new(last + 1) { |index| cells[index] }
      end.compact
    end

    def parse_shared_strings
      xml = read_entry(SHARED_STRINGS_PATH)
      return [] if xml.nil?

      doc = Nokogiri::XML(xml)
      doc.remove_namespaces!
      doc.xpath('//si').map { |si| si.xpath('.//t').map(&:text).join }
    end

    def cell_value(cell, shared_strings)
      case cell['t']
      when 's'
        shared_strings[cell.xpath('./v').text.to_i]
      when 'inlineStr'
        cell.xpath('./is//t').map(&:text).join
      when 'str'
        cell.xpath('./v').text
      else
        value = cell.xpath('./v').text
        # Trim the trailing ".0" that spreadsheets keep for whole numbers.
        value = value.sub(/\.0+\z/, '') if value.match?(/\A-?\d+\.0+\z/)
        value
      end
    end

    # "BC12" => 54 (zero based column index)
    def column_index(reference)
      letters = reference.to_s[/\A[A-Z]+/]
      return nil if letters.blank?

      letters.each_char.reduce(0) { |index, char| (index * 26) + (char.ord - 64) } - 1
    end

    def read_entry(name)
      # rubyzip's open_buffer returns the archive handle, not the block value.
      data = nil
      Zip::File.open_buffer(File.binread(@path)) do |zip|
        entry = zip.find_entry(name)
        data = zip.read(entry) if entry
      end
      data
    end
  end
end
