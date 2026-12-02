module TestCaseManagement
  module Export
    # Minimal RTF renderer (a table plus a title) with no gem dependency.
    # Text is emitted as \uN escapes so any Unicode content (including Japanese
    # and Chinese) survives the round trip.
    class Rtf
      TABLE_WIDTH = 9000 # twips
      CELL_MARGIN = 108

      class << self
        def generate(title, headers, rows)
          rtf = +'{\rtf1\ansi\ansicpg1252\deff0{\fonttbl{\f0\fswiss Helvetica;}}'
          rtf << "\\viewkind4\\uc1\\pard\\f0\\fs22\\b #{escape(title)}\\b0\\fs18\\par\\par\n"
          append_table(rtf, headers, rows)
          rtf << '}'
          rtf
        end

        private

        def append_table(rtf, headers, rows)
          column_count = headers.size
          return if column_count.zero?

          width = TABLE_WIDTH / column_count
          cell_definitions =
            Array.new(column_count) do |index|
              "\\clbrdrt\\brdrs\\brdrw10\\clbrdrl\\brdrs\\brdrw10" \
                "\\clbrdrb\\brdrs\\brdrw10\\clbrdrr\\brdrs\\brdrw10" \
                "\\cellx#{(index + 1) * width}"
            end.join

          append_row(rtf, headers, cell_definitions, bold: true)
          rows.each { |row| append_row(rtf, row, cell_definitions, bold: false) }
        end

        def append_row(rtf, values, cell_definitions, bold:)
          rtf << "\\trowd\\trgaph#{CELL_MARGIN}\\trleft0#{cell_definitions}\n"
          values.each do |value|
            rtf << (bold ? '\\b ' : '')
            rtf << "#{escape(value)}\\b0\\cell "
          end
          rtf << "\\row\n"
        end

        def escape(value)
          value.to_s.each_char.map { |char| escape_char(char) }.join
        end

        def escape_char(char)
          case char
          when '\\' then '\\\\'
          when '{' then '\\{'
          when '}' then '\\}'
          when "\n" then '\\line '
          else
            code = char.ord
            if code < 0x80
              char
            elsif code <= 0xFFFF
              "\\u#{code > 0x7FFF ? code - 0x10000 : code}?"
            else
              # Outside the BMP: emit a UTF-16 surrogate pair.
              code -= 0x10000
              high = 0xD800 + (code >> 10)
              low = 0xDC00 + (code & 0x3FF)
              "\\u#{high - 0x10000}?\\u#{low - 0x10000}?"
            end
          end
        end
      end
    end
  end
end
