module TestCaseManagement
  # Lets the import wizard accept .xlsx uploads in addition to CSV files. The
  # spreadsheet is converted to rows on the fly; nothing else in the import
  # pipeline changes (column mapping, preview and validation stay identical).
  module ImportSpreadsheet
    def read_rows(&block)
      return super unless spreadsheet_file?

      TestCaseManagement::XlsxReader.new(filepath).each_row(&block)
    end

    private

    def spreadsheet_file?
      return false if filepath.blank? || !File.exist?(filepath)

      # XLSX files are ZIP archives, so they start with "PK".
      File.binread(filepath, 2) == 'PK'
    end
  end
end
