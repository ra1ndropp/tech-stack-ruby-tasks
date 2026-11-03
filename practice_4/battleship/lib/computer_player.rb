module Battleship
  class ComputerPlayer
    def initialize
      @hits = []
    end

    def next_shot(board)
      targets = target_candidates(board)
      return targets.sample unless targets.empty?

      free = free_cells(board)
      raise GameError, "Немає доступних клітинок для пострілу." if free.empty?

      free.sample
    end

    def report(cell, result)
      return unless result.hit?

      if result.sunk?
        @hits.clear
      else
        @hits << cell
      end
    end

    private

    def free_cells(board)
      cells = []
      Board::SIZE.times do |row|
        Board::SIZE.times do |col|
          cells << [row, col] unless board.shot_at?(row, col)
        end
      end
      cells
    end

    def target_candidates(board)
      return [] if @hits.empty?

      candidates =
        if @hits.length == 1
          row, col = @hits.first
          [[row - 1, col], [row + 1, col], [row, col - 1], [row, col + 1]]
        elsif @hits.map(&:first).uniq.length == 1
          row = @hits.first.first
          cols = @hits.map(&:last)
          [[row, cols.min - 1], [row, cols.max + 1]]
        else
          col = @hits.first.last
          rows = @hits.map(&:first)
          [[rows.min - 1, col], [rows.max + 1, col]]
        end

      candidates.select { |row, col| Board.inside?(row, col) && !board.shot_at?(row, col) }
    end
  end
end
