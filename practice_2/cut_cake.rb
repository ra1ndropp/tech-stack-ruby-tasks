def cut_cake(cake)
  rows = cake.lines.map { |r| r.gsub(/\s/, "").gsub("о", "o") }.reject(&:empty?)
  return [] if rows.empty? || rows.map(&:size).uniq.size != 1

  h = rows.size
  w = rows.first.size
  n = rows.sum { |r| r.count("o") }
  return [] unless (2..9).cover?(n)
  return [] unless (h * w) % n == 0

  area = h * w / n
  shapes = (1..area).select { |a| (area % a).zero? }
                    .map { |ph| [ph, area / ph] }
                    .select { |ph, pw| ph <= h && pw <= w }
                    .sort_by { |_, pw| -pw }

  used = Array.new(h) { Array.new(w, false) }

  solve = nil
  solve = lambda do |placed|
    return [] if placed == n

    r, c = nil
    h.times do |i|
      j = used[i].index(false)
      if j
        r = i
        c = j
        break
      end
    end

    shapes.each do |ph, pw|
      next if r + ph > h || c + pw > w

      cells = (r...r + ph).to_a.product((c...c + pw).to_a)
      next if cells.any? { |i, j| used[i][j] }
      next unless cells.count { |i, j| rows[i][j] == "o" } == 1

      cells.each { |i, j| used[i][j] = true }
      tail = solve.call(placed + 1)
      cells.each { |i, j| used[i][j] = false }

      return [[r, c, ph, pw]] + tail if tail
    end
    nil
  end

  result = solve.call(0)
  return [] unless result

  result.map do |t, l, ph, pw|
    (t...t + ph).map { |i| rows[i][l, pw] }.join("\n")
  end
end

def read_positive_int(prompt)
  loop do
    print prompt
    line = STDIN.gets
    abort "\nВведення перервано" if line.nil?
    value = Integer(line.strip, exception: false)
    return value if value && value > 0

    puts "Введіть додатне ціле число"
  end
end

def read_row(index, width)
  loop do
    print "Рядок #{index}: "
    line = STDIN.gets
    abort "\nВведення перервано" if line.nil?
    line = line.strip.gsub("о", "o")
    return line if line.size == width && line.match?(/\A[.o]+\z/)

    puts "Рядок має містити рівно #{width} символів: '.' (порожньо) або 'o' (родзинка)"
  end
end

if __FILE__ == $PROGRAM_NAME
  height = read_positive_int("Кількість рядків: ")
  width = read_positive_int("Кількість стовпців: ")

  puts "Вводьте пиріг по одному рядку ('.' - порожньо, 'o' - родзинка)"
  rows = (1..height).map { |i| read_row(i, width) }
  raisins = rows.sum { |r| r.count("o") }

  if !(2..9).cover?(raisins)
    puts "Кількість родзинок має бути від 2 до 9, а зараз їх #{raisins}"
  else
    pieces = cut_cake(rows.join("\n"))

    if pieces.empty?
      puts "Розв'язку не існує"
    else
      pieces.each_with_index do |piece, i|
        puts "шматок #{i + 1}:", piece
        puts unless i == pieces.size - 1
      end
    end
  end
end