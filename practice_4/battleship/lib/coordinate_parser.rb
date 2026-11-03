module Battleship
  module CoordinateParser
    PATTERN = /\A([A-J])\s*(10|[1-9])\z/

    def self.parse(input)
      text = input.to_s.strip.upcase
      match = PATTERN.match(text)
      raise InvalidCoordinateError.new(input.to_s.strip) unless match

      [match[2].to_i - 1, match[1].ord - "A".ord]
    end

    def self.label(row, col)
      "#{("A".ord + col).chr}#{row + 1}"
    end
  end
end
