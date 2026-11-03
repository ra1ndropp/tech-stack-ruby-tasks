module Battleship
  module Renderer
    SYMBOLS = { ship: "#", hit: "X", miss: "o", unknown: "." }.freeze
    HEADER = ("A".."J").to_a.join(" ").freeze
    GAP = "      ".freeze
    PLAYER_TITLE = "ВАШЕ ПОЛЕ".freeze
    ENEMY_TITLE = "ПОЛЕ СУПЕРНИКА".freeze

    def self.render(player_board, enemy_board)
      lines = []
      lines << "    #{PLAYER_TITLE.ljust(19)}#{GAP}    #{ENEMY_TITLE}"
      lines << "    #{HEADER}#{GAP}    #{HEADER}"
      Board::SIZE.times do |row|
        left = row_line(player_board, row, true)
        right = row_line(enemy_board, row, false)
        lines << "#{format('%2d', row + 1)}  #{left}#{GAP}#{format('%2d', row + 1)}  #{right}"
      end
      lines << "Кораблів залишилось: ви - #{player_board.ships_left}, комп'ютер - #{enemy_board.ships_left}"
      lines << "Умовні позначки: # корабель, X влучання, o промах, . невідомо"
      lines.join("\n")
    end

    def self.row_line(board, row, reveal)
      Array.new(Board::SIZE) do |col|
        SYMBOLS[board.cell_state(row, col, reveal_ships: reveal)]
      end.join(" ")
    end
  end
end
