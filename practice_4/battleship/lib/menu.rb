module Battleship
  class Menu
    RULES = <<~TEXT

      ПРАВИЛА ГРИ "МОРСЬКИЙ БІЙ"
      - Поле має розмір 10x10: стовпці A-J, рядки 1-10.
      - У кожного гравця 10 кораблів: один 4-клітинний, два 3-клітинні,
        три 2-клітинні та чотири 1-клітинні.
      - Кораблі не перетинаються і не торкаються, навіть по діагоналі.
      - Щоб зробити постріл, введіть координати, наприклад A1 або J10.
      - Після влучання або знищення корабля гравець стріляє ще раз.
      - Після знищення корабля навколишні клітинки позначаються як промахи.
      - Повторний постріл в одну клітинку неможливий.
      - Виграє той, хто першим знищить усі кораблі іншого гравця.
      - Під час гри введіть q, щоб повернутися до меню (гра не зараховується).
    TEXT

    def initialize(statistics)
      @statistics = statistics
    end

    def run
      loop do
        print_menu
        choice = read_choice
        break if choice.nil?

        case choice
        when "1" then start_game
        when "2" then puts RULES
        when "3" then puts "\n#{@statistics}"
        when "4" then break
        else puts "Помилка: оберіть пункт від 1 до 4."
        end
      end
      puts "\nДо побачення!"
    end

    private

    def print_menu
      puts "\n=== МОРСЬКИЙ БІЙ ==="
      puts "1. Нова гра"
      puts "2. Правила"
      puts "3. Статистика"
      puts "4. Вихід"
      print "Ваш вибір > "
    end

    def read_choice
      line = $stdin.gets
      line&.strip
    end

    def start_game
      Game.new(@statistics).play
    rescue GameError => e
      puts "Помилка гри: #{e.message}"
    end
  end
end
