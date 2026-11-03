module Battleship
  class Game
    EXIT_WORDS = %w[q exit].freeze

    def initialize(statistics)
      @statistics = statistics
      @player_board = Board.new
      @computer_board = Board.new
      @computer = ComputerPlayer.new
    end

    def play
      @player_board.place_fleet_randomly
      @computer_board.place_fleet_randomly
      puts "\nГра почалася! Вводьте координати (наприклад, B7). Для виходу в меню введіть q."

      loop do
        show_boards
        return :abandoned if player_turn == :abandoned
        return finish(:win) if @computer_board.all_sunk?

        computer_turn
        return finish(:loss) if @player_board.all_sunk?
      end
    end

    private

    def player_turn
      loop do
        outcome = read_player_shot
        return :abandoned if outcome == :abandoned

        cell, result = outcome
        puts player_message(cell, result)
        return :done if !result.hit? || @computer_board.all_sunk?

        puts "Ви стріляєте ще раз."
        show_boards
      end
    end

    def read_player_shot
      loop do
        print "\nВаш постріл > "
        line = $stdin.gets
        return :abandoned if line.nil?

        text = line.strip
        return :abandoned if EXIT_WORDS.include?(text.downcase)

        begin
          cell = CoordinateParser.parse(text)
          return [cell, @computer_board.shoot(*cell)]
        rescue GameError => e
          puts "Помилка: #{e.message}"
        end
      end
    end

    def computer_turn
      loop do
        cell = @computer.next_shot(@player_board)
        result = @player_board.shoot(*cell)
        @computer.report(cell, result)
        puts computer_message(cell, result)
        return if !result.hit? || @player_board.all_sunk?

        puts "Комп'ютер стріляє ще раз."
      end
    rescue GameError => e
      puts "Помилка ходу комп'ютера: #{e.message}"
    end

    def player_message(cell, result)
      label = CoordinateParser.label(*cell)
      case result.status
      when :miss then "#{label}: промах."
      when :hit then "#{label}: влучання!"
      else "#{label}: корабель знищено (розмір: #{result.ship.size})!"
      end
    end

    def computer_message(cell, result)
      label = CoordinateParser.label(*cell)
      case result.status
      when :miss then "Комп'ютер стріляє в #{label}: промах."
      when :hit then "Комп'ютер стріляє в #{label}: влучання!"
      else "Комп'ютер стріляє в #{label}: ваш корабель (розмір: #{result.ship.size}) знищено!"
      end
    end

    def show_boards
      puts
      puts Renderer.render(@player_board, @computer_board)
    end

    def finish(outcome)
      show_boards
      if outcome == :win
        @statistics.record_win
        puts "\nВітаємо! Ви знищили всі кораблі та перемогли!"
      else
        @statistics.record_loss
        puts "\nВсі ваші кораблі знищено. Комп'ютер переміг."
      end
      outcome
    end
  end
end
