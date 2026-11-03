module Battleship
  class Ship
    attr_reader :size, :cells

    def initialize(cells)
      @cells = cells.freeze
      @size = cells.length
      @hits = []
    end

    def occupies?(row, col)
      @cells.include?([row, col])
    end

    def hit!(row, col)
      cell = [row, col]
      @hits << cell if occupies?(row, col) && !@hits.include?(cell)
    end

    def sunk?
      @hits.length == @size
    end
  end
end
