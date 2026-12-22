class Sudoku
  SOLUTION_4X4 = [
    [1, 2, 3, 4],
    [3, 4, 1, 2],
    [2, 1, 4, 3],
    [4, 3, 2, 1]
  ].freeze

  SOLUTION_9X9 = [
    [5, 3, 4, 6, 7, 8, 9, 1, 2],
    [6, 7, 2, 1, 9, 5, 3, 4, 8],
    [1, 9, 8, 3, 4, 2, 5, 6, 7],
    [8, 5, 9, 7, 6, 1, 4, 2, 3],
    [4, 2, 6, 8, 5, 3, 7, 9, 1],
    [7, 1, 3, 9, 2, 4, 8, 5, 6],
    [9, 6, 1, 5, 3, 7, 2, 8, 4],
    [2, 8, 7, 4, 1, 9, 6, 3, 5],
    [3, 4, 5, 2, 8, 6, 1, 7, 9]
  ].freeze

  PUZZLE_4X4_LEVEL_1 = [
    [1, 0, 3, 4],
    [3, 4, 0, 2],
    [0, 1, 4, 3],
    [4, 3, 2, 0]
  ].freeze

  PUZZLE_4X4_LEVEL_2 = [
    [1, 0, 0, 4],
    [0, 4, 1, 0],
    [0, 1, 4, 0],
    [4, 0, 0, 1]
  ].freeze

  PUZZLE_4X4_LEVEL_3 = [
    [1, 0, 0, 0],
    [0, 4, 0, 2],
    [2, 0, 4, 0],
    [0, 3, 0, 1]
  ].freeze

  PUZZLE_9X9_LEVEL_1 = [
    [5, 3, 0, 0, 7, 8, 9, 1, 0],
    [6, 7, 0, 1, 9, 5, 0, 4, 0],
    [0, 9, 8, 0, 4, 0, 0, 6, 0],
    [8, 0, 0, 0, 6, 1, 0, 0, 3],
    [4, 2, 0, 8, 5, 3, 0, 0, 1],
    [7, 0, 0, 0, 2, 0, 8, 0, 6],
    [9, 6, 0, 0, 3, 0, 2, 8, 0],
    [0, 8, 0, 4, 1, 9, 0, 0, 5],
    [0, 4, 0, 0, 8, 0, 0, 7, 9]
  ].freeze

  PUZZLE_9X9_LEVEL_2 = [
    [5, 3, 0, 0, 7, 0, 0, 0, 0],
    [6, 0, 0, 1, 9, 5, 0, 0, 0],
    [0, 9, 8, 0, 0, 0, 0, 6, 0],
    [8, 0, 0, 0, 6, 0, 0, 0, 3],
    [4, 0, 0, 8, 0, 3, 0, 0, 1],
    [7, 0, 0, 0, 2, 0, 0, 0, 6],
    [0, 6, 0, 0, 0, 0, 2, 8, 0],
    [0, 0, 0, 4, 1, 9, 0, 0, 5],
    [0, 0, 0, 0, 8, 0, 0, 7, 9]
  ].freeze

  PUZZLE_9X9_LEVEL_3 = [
    [5, 3, 0, 0, 0, 0, 0, 0, 0],
    [6, 0, 0, 1, 9, 5, 0, 0, 0],
    [0, 0, 8, 0, 0, 0, 0, 6, 0],
    [8, 0, 0, 0, 6, 0, 0, 0, 3],
    [0, 0, 0, 8, 0, 3, 0, 0, 1],
    [7, 0, 0, 0, 2, 0, 0, 0, 6],
    [0, 6, 0, 0, 0, 0, 2, 8, 0],
    [0, 0, 0, 4, 1, 9, 0, 0, 0],
    [0, 0, 0, 0, 8, 0, 0, 0, 0]
  ].freeze

  SOLUTIONS = { 4 => SOLUTION_4X4, 9 => SOLUTION_9X9 }.freeze

  PUZZLES = {
    4 => { 1 => PUZZLE_4X4_LEVEL_1, 2 => PUZZLE_4X4_LEVEL_2, 3 => PUZZLE_4X4_LEVEL_3 },
    9 => { 1 => PUZZLE_9X9_LEVEL_1, 2 => PUZZLE_9X9_LEVEL_2, 3 => PUZZLE_9X9_LEVEL_3 }
  }.freeze

  LEVEL_NAMES = { 1 => 'легкий', 2 => 'середній', 3 => 'складний' }.freeze

  def initialize(size, level, randomize: false)
    @size = size
    @box = Math.sqrt(size).to_i
    @solution = SOLUTIONS[size].map(&:dup)
    @grid = PUZZLES[size][level].map(&:dup)
    if randomize
      digits = [0] + (1..size).to_a.shuffle
      @grid.each { |row| row.map! { |value| digits[value] } }
      @solution.each { |row| row.map! { |value| digits[value] } }
    end
    @fixed = @grid.map { |row| row.map { |v| v != 0 } }
    @history = []
    @moves = 0
    @errors = 0
    @hints = 0
  end

  def play
    print_help
    loop do
      print_board
      print 'Ваш хід > '
      line = $stdin.gets
      if line.nil?
        puts "\nВведення завершено."
        break
      end
      command = line.strip.downcase

      case command
      when 'q', 'quit' then puts 'Гру завершено достроково.'; break
      when 'u', 'undo' then undo
      when 'h', 'hint' then hint
      when '?', 'help' then print_help
      else
        handle_move(command)
      end

      if won?
        print_board
        puts 'Вітаємо! Ви правильно заповнили все поле!'
        break
      end
    end
    print_stats
  end

  private

  def print_board
    separator = '   +' + (['-' * (@box * 2 + 1)] * @box).join('+') + '+'
    header = '     ' + (1..@size).each_slice(@box).map { |g| g.join(' ') }.join('   ')

    puts
    puts header
    puts separator
    @grid.each_with_index do |row, i|
      cells = row.map { |v| v.zero? ? '.' : v.to_s }
      blocks = cells.each_slice(@box).map { |g| " #{g.join(' ')} |" }.join
      puts "#{i + 1}  |#{blocks}"
      puts separator if ((i + 1) % @box).zero?
    end
    puts
  end

  def print_help
    puts <<~HELP

      === СУДОКУ #{@size}x#{@size} ===
      Заповніть поле числами 1-#{@size} так, щоб вони не повторювались
      у рядках, стовпцях та блоках #{@box}x#{@box}.

      Команди:
        <рядок> <стовпець> <число>   - зробити хід, напр.: 1 2 3
        <рядок> <стовпець> 0         - очистити клітинку
        u  - скасувати останній хід
        h  - підказка
        ?  - довідка
        q  - вийти з гри
    HELP
  end

  def print_stats
    puts "\nСтатистика: ходів - #{@moves}, помилок - #{@errors}, підказок - #{@hints}"
  end

  def handle_move(command)
    parts = command.split
    unless parts.size == 3 && parts.all? { |p| p.match?(/\A\d+\z/) }
      return error('Некоректне введення. Формат: рядок стовпець число (напр. 1 2 3).')
    end

    row, col, num = parts.map(&:to_i)
    unless row.between?(1, @size) && col.between?(1, @size)
      return error("Рядок і стовпець мають бути від 1 до #{@size}.")
    end
    unless num.between?(0, @size)
      return error("Число має бути від 1 до #{@size} (0 - очистити).")
    end

    r = row - 1
    c = col - 1
    return error('Початкові числа змінювати заборонено!') if @fixed[r][c]

    if num != 0
      conflict = find_conflict(r, c, num)
      return error(conflict) if conflict
    end

    place(r, c, num)
  end

  def place(r, c, num)
    @history << [r, c, @grid[r][c]]
    @grid[r][c] = num
    @moves += 1
  end

  def undo
    return puts('Немає ходів для скасування.') if @history.empty?

    r, c, old = @history.pop
    @grid[r][c] = old
    puts "Скасовано хід: клітинка (#{r + 1}, #{c + 1}) -> #{old.zero? ? 'порожньо' : old}."
  end

  def hint
    candidates = []
    @size.times do |r|
      @size.times do |c|
        next if @fixed[r][c] || @grid[r][c] == @solution[r][c]

        candidates << [r, c] unless find_conflict(r, c, @solution[r][c])
      end
    end

    if candidates.empty?
      return puts('Підказку дати неможливо: скасуйте або очистіть числа, що не збігаються з розв\'язком.')
    end

    r, c = candidates.sample
    place(r, c, @solution[r][c])
    @hints += 1
    puts "Підказка: у клітинку (#{r + 1}, #{c + 1}) поставлено #{@solution[r][c]}."
  end

  def find_conflict(r, c, num)
    @size.times do |i|
      return "Число #{num} уже є в рядку #{r + 1}." if i != c && @grid[r][i] == num
      return "Число #{num} уже є в стовпці #{c + 1}." if i != r && @grid[i][c] == num
    end

    br = (r / @box) * @box
    bc = (c / @box) * @box
    @box.times do |i|
      @box.times do |j|
        rr = br + i
        cc = bc + j
        next if rr == r && cc == c

        return "Число #{num} уже є в цьому блоці #{@box}x#{@box}." if @grid[rr][cc] == num
      end
    end
    nil
  end

  def won?
    return false if @grid.flatten.include?(0)

    @size.times do |r|
      @size.times do |c|
        return false if find_conflict(r, c, @grid[r][c])
      end
    end
    true
  end

  def error(message)
    @errors += 1
    puts message
  end
end

def ask(prompt, valid)
  loop do
    puts prompt
    print '> '
    input = $stdin.gets
    exit if input.nil?
    value = input.strip.to_i
    return value if valid.include?(value)

    puts "Введіть одне з: #{valid.join(', ')}."
  end
end

box_size = ask("Оберіть розмір блоків\n2 — блоки 2×2, поле 4×4\n3 — блоки 3×3, поле 9×9", [2, 3])
size = box_size**2
choice = ask("Оберіть поле\n1 — легкий рівень\n2 — середній рівень\n3 — складний рівень\n4 — випадкове поле", [1, 2, 3, 4])
randomize = choice == 4
level = randomize ? Sudoku::PUZZLES[size].keys.sample : choice
Sudoku.new(size, level, randomize: randomize).play