module TestCaseManagement
  module Export
    # PDF renderer built on Redmine's own rbpdf wrapper, so the font, page size
    # and CJK handling follow the user's Redmine locale (general_pdf_fontname).
    class PDF
      LANDSCAPE_USABLE_WIDTH = 277 # mm, A4 landscape minus Redmine's margins
      MAX_CELL_LENGTH = 500

      class << self
        def generate(title, headers, rows, language)
          pdf = Redmine::Export::PDF::ITCPDF.new(language, 'L')
          pdf.set_title(title)
          pdf.alias_nb_pages
          pdf.footer_date = pdf.format_date(User.current.today)
          pdf.add_page

          pdf.set_font('', 'B', 12)
          pdf.RDMCell(0, 8, title, 0, 1)
          pdf.ln(2)

          column_width = headers.empty? ? LANDSCAPE_USABLE_WIDTH : LANDSCAPE_USABLE_WIDTH.to_f / headers.size
          pdf.set_font('', 'B', 8)
          headers.each { |header| pdf.RDMCell(column_width, 6, header, 1, 0, 'L', 1) }
          pdf.ln

          pdf.set_font('', '', 8)
          rows.each do |row|
            row.each { |value| pdf.RDMCell(column_width, 5, truncate(value), 1, 0, 'L') }
            pdf.ln
          end

          pdf.output
        end

        private

        def truncate(value)
          value.to_s[0, MAX_CELL_LENGTH]
        end
      end
    end
  end
end
