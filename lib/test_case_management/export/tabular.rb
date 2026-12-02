module TestCaseManagement
  module Export
    # Renders the current query result (the same columns and values as the CSV
    # export) as Excel, RTF or PDF. Included by the plugin controllers.
    module Tabular
      EXPORT_FORMATS = %w[xls rtf pdf].freeze

      private

      # +extra+ holds columns that are not part of the query, as an ordered
      # hash of caption => callable (e.g. the test cases of a test plan).
      def render_tabular(items, query, filename, extra: {})
        headers = query.columns.map { |column| column.caption.to_s } + extra.keys
        rows =
          items.map do |item|
            query.columns.map { |column| csv_content(column, item).to_s } +
              extra.values.map { |callable| callable.call(item).to_s }
          end
        title = filename.tr('_', ' ').capitalize

        case params[:format].to_s
        when 'xls'
          send_data(Export::Xls.generate(title, headers, rows),
                    :type => 'application/vnd.ms-excel', :filename => "#{filename}.xls")
        when 'rtf'
          send_data(Export::Rtf.generate(title, headers, rows),
                    :type => 'application/rtf', :filename => "#{filename}.rtf")
        when 'pdf'
          send_data(Export::PDF.generate(title, headers, rows, current_language),
                    :type => 'application/pdf', :filename => "#{filename}.pdf")
        else
          raise ArgumentError, "Unsupported export format: #{params[:format].inspect}"
        end
      end
    end
  end
end
