#!/usr/bin/env ruby
# frozen_string_literal: true

require "json"
require "date"

CATEGORIES = %w[food transport study entertainment other].freeze
MAX_DESCRIPTION = 200
DEFAULT_DATA_FILE = File.join(__dir__, "expenses.json")
MAX_SHOWN_PROBLEMS = 10

DATE_RE = /\A[0-9]{4}-[0-9]{2}-[0-9]{2}\z/.freeze
DIGITS_RE = /\A[0-9]+\z/.freeze

class DataFileError < StandardError; end

def strip_all(text)
  text.gsub(/\A[[:space:]]+|[[:space:]]+\z/, "")
end

def parse_date(text)
  return nil unless text.is_a?(String) && text.match?(DATE_RE)

  date = Date.strptime(text, "%Y-%m-%d")
  date.year >= 1 ? date : nil
rescue ArgumentError
  nil
end

def validate_record(raw, id_required: true)
  return [nil, ["запис має бути JSON-об'єктом"]] unless raw.is_a?(Hash)

  errors = []
  rec = {}

  if !raw.key?("id")
    errors << "відсутнє поле id" if id_required
    rec["id"] = nil
  elsif !raw["id"].is_a?(Integer) || raw["id"] <= 0
    errors << "id має бути додатним цілим числом"
  else
    rec["id"] = raw["id"]
  end

  if !raw.key?("date")
    errors << "відсутнє поле date"
  elsif parse_date(raw["date"]).nil?
    errors << "date має бути реальною датою у форматі YYYY-MM-DD"
  else
    rec["date"] = raw["date"]
  end

  if !raw.key?("amount_in_kopecks")
    errors << "відсутнє поле amount_in_kopecks"
  elsif !raw["amount_in_kopecks"].is_a?(Integer) || raw["amount_in_kopecks"] <= 0
    errors << "amount_in_kopecks має бути додатним цілим числом"
  else
    rec["amount_in_kopecks"] = raw["amount_in_kopecks"]
  end

  if !raw.key?("category")
    errors << "відсутнє поле category"
  elsif !CATEGORIES.include?(raw["category"])
    errors << "category має бути однією з: #{CATEGORIES.join(', ')}"
  else
    rec["category"] = raw["category"]
  end

  if !raw.key?("description")
    errors << "відсутнє поле description"
  elsif !raw["description"].is_a?(String)
    errors << "description має бути рядком"
  else
    desc = strip_all(raw["description"])
    if desc.empty?
      errors << "description не може бути порожнім"
    elsif desc.length > MAX_DESCRIPTION
      errors << "description довший за #{MAX_DESCRIPTION} символів"
    else
      rec["description"] = desc
    end
  end

  errors.empty? ? [rec, []] : [nil, errors]
end

def format_problems(title, problems)
  lines = [title] + problems.first(MAX_SHOWN_PROBLEMS).map { |p| "  - #{p}" }
  hidden = problems.size - MAX_SHOWN_PROBLEMS
  lines << "  ... та ще проблем: #{hidden}" if hidden.positive?
  lines.join("\n")
end

def read_text(path)
  text = File.read(path, encoding: "bom|utf-8")
  raise DataFileError, "Файл не є коректним UTF-8." unless text.valid_encoding?

  text
rescue Errno::ENOENT
  raise
rescue SystemCallError, IOError => e
  raise DataFileError, "Не вдалося прочитати файл: #{e.message}"
end

def parse_json(text)
  JSON.parse(text)
rescue JSON::ParserError => e
  raise DataFileError, "Некоректний JSON: #{e.message[0, 200]}"
end

def load_expenses(path)
  begin
    text = read_text(path)
  rescue Errno::ENOENT
    return []
  end

  raise DataFileError, "Файл порожній (очікувався JSON-масив, напр. [])." if strip_all(text).empty?

  data = parse_json(text)
  raise DataFileError, "Корінь JSON має бути масивом записів." unless data.is_a?(Array)

  expenses = []
  problems = []
  seen = {}
  data.each_with_index do |item, i|
    rec, errors = validate_record(item)
    if rec.nil?
      problems << "запис №#{i + 1}: #{errors.join('; ')}"
    elsif seen[rec["id"]]
      problems << "запис №#{i + 1}: повторений id #{rec['id']}"
    else
      seen[rec["id"]] = true
      expenses << rec
    end
  end

  raise DataFileError, format_problems("Файл містить некоректні записи:", problems) unless problems.empty?

  expenses
end

def save_expenses(path, expenses)
  tmp = "#{path}.#{Process.pid}.tmp"
  begin
    File.open(tmp, "w:utf-8") do |f|
      f.write(JSON.pretty_generate(expenses))
      f.write("\n")
      f.flush
      f.fsync
    end
    File.rename(tmp, path)
  rescue StandardError, SystemCallError
    File.delete(tmp) if File.exist?(tmp)
    raise
  end
end

def format_money(kopecks)
  format("%d.%02d", kopecks / 100, kopecks % 100)
end

def one_line(text, limit = 40)
  text = text.split.join(" ")
  text.length <= limit ? text : "#{text[0, limit - 1]}…"
end

def sorted_rows(expenses)
  expenses.sort_by { |e| [e["date"], e["id"]] }
end

def print_table(rows)
  if rows.empty?
    puts "Записів немає."
    return
  end
  puts "#{'ID'.rjust(5)}  #{'Дата'.ljust(10)}  #{'Сума, грн'.rjust(14)}  #{'Категорія'.ljust(13)}  Опис"
  puts "-" * 88
  rows.each do |r|
    puts "#{r['id'].to_s.rjust(5)}  #{r['date'].ljust(10)}  " \
           "#{format_money(r['amount_in_kopecks']).rjust(14)}  " \
           "#{r['category'].ljust(13)}  #{one_line(r['description'])}"
  end
  puts "-" * 88
  total = rows.sum { |r| r["amount_in_kopecks"] }
  puts "Записів: #{rows.size}. Разом: #{format_money(total)} грн"
end

def ask(prompt)
  print prompt
  $stdout.flush
  line = $stdin.gets
  raise EOFError if line.nil?

  strip_all(line.chomp)
end

def ask_yes_no(prompt)
  loop do
    case ask("#{prompt} (т/н): ").downcase
    when "т", "так", "y", "yes" then return true
    when "н", "ні", "n", "no" then return false
    else puts "Помилка: відповідайте «т» (так) або «н» (ні)."
    end
  end
end

def prompt_date(prompt)
  loop do
    text = ask(prompt)
    return nil if text.empty?
    return text if parse_date(text)

    puts "Помилка: потрібна реальна дата у форматі YYYY-MM-DD (напр. 2025-03-14)."
  end
end

def prompt_optional_date(prompt)
  loop do
    text = ask(prompt)
    return nil if text.empty?

    parsed = parse_date(text)
    return parsed if parsed

    puts "Помилка: потрібна реальна дата у форматі YYYY-MM-DD."
  end
end

def prompt_amount
  loop do
    text = ask("Сума в копійках (ціле число, напр. 12550 = 125.50 грн): ")
    return nil if text.empty?

    if text.match?(DIGITS_RE)
      value = text.to_i
      return value if value.positive?
    end
    puts "Помилка: сума має бути додатним цілим числом копійок."
  end
end

def category_menu
  CATEGORIES.each_with_index.map { |c, i| "#{i + 1}=#{c}" }.join(", ")
end

def parse_category(text)
  text = text.downcase
  return text if CATEGORIES.include?(text)
  return CATEGORIES[text.to_i - 1] if text.match?(DIGITS_RE) && text.to_i.between?(1, CATEGORIES.size)

  nil
end

def prompt_category
  loop do
    text = ask("Категорія (#{category_menu}): ")
    return nil if text.empty?

    category = parse_category(text)
    return category if category

    puts "Помилка: оберіть назву категорії або номер зі списку."
  end
end

def prompt_description
  loop do
    text = ask("Опис (до #{MAX_DESCRIPTION} символів): ")
    return nil if text.empty?
    return text if text.length <= MAX_DESCRIPTION

    puts "Помилка: опис задовгий (#{text.length} символів, максимум #{MAX_DESCRIPTION})."
  end
end

class ExpenseTracker
  attr_reader :expenses

  def initialize(path, expenses)
    @path = path
    @expenses = expenses
  end

  def commit(new_expenses)
    old = @expenses
    @expenses = new_expenses
    begin
      save_expenses(@path, new_expenses)
    rescue SystemCallError, IOError => e
      @expenses = old
      puts "Помилка збереження: #{e.message}"
      puts "Зміни НЕ застосовано, попередній стан відновлено."
      return false
    end
    true
  end

  def next_id
    (@expenses.map { |e| e["id"] }.max || 0) + 1
  end

  def add_expense
    puts "\n--- Додавання витрати (порожній ввід — скасувати) ---"
    day = prompt_date("Дата (YYYY-MM-DD): ")
    return puts("Додавання скасовано.") if day.nil?

    amount = prompt_amount
    return puts("Додавання скасовано.") if amount.nil?

    category = prompt_category
    return puts("Додавання скасовано.") if category.nil?

    description = prompt_description
    return puts("Додавання скасовано.") if description.nil?

    record = {
      "id" => next_id,
      "date" => day,
      "amount_in_kopecks" => amount,
      "category" => category,
      "description" => description
    }
    puts "Витрату додано (id #{record['id']}, #{format_money(amount)} грн)." if commit(@expenses + [record])
  end

  def list_all
    puts "\n--- Усі витрати ---"
    print_table(sorted_rows(@expenses))
  end

  def filter_expenses
    puts "\n--- Фільтрація (порожній ввід — без обмеження) ---"
    category = nil
    loop do
      text = ask("Категорія (#{category_menu}): ")
      break if text.empty?

      category = parse_category(text)
      break if category

      puts "Помилка: оберіть назву категорії або номер зі списку."
    end

    start = finish = nil
    loop do
      start = prompt_optional_date("Дата від (YYYY-MM-DD): ")
      finish = prompt_optional_date("Дата до  (YYYY-MM-DD): ")
      if start && finish && start > finish
        puts "Помилка: початок періоду пізніше за кінець. Введіть період ще раз."
        next
      end
      break
    end

    rows = @expenses.select do |e|
      d = parse_date(e["date"])
      (category.nil? || e["category"] == category) &&
        (start.nil? || d >= start) &&
        (finish.nil? || d <= finish)
    end
    puts
    print_table(sorted_rows(rows))
  end

  def delete_expense
    puts "\n--- Видалення витрати (порожній ввід — скасувати) ---"
    text = ask("Ідентифікатор витрати: ")
    return puts("Видалення скасовано.") if text.empty?
    return puts("Помилка: ідентифікатор — додатне ціле число.") unless text.match?(DIGITS_RE) && text.to_i.positive?

    target = text.to_i
    found = @expenses.find { |e| e["id"] == target }
    return puts("Витрату з id #{target} не знайдено.") if found.nil?

    print_table([found])
    return puts("Видалення скасовано.") unless ask_yes_no("Видалити цей запис?")

    puts "Витрату #{target} видалено." if commit(@expenses.reject { |e| e["id"] == target })
  end

  def show_stats
    puts "\n--- Статистика ---"
    return puts("Даних немає.") if @expenses.empty?

    count = @expenses.size
    total = @expenses.sum { |e| e["amount_in_kopecks"] }
    average = (2 * total + count) / (2 * count)
    biggest = @expenses.max_by { |e| [e["amount_in_kopecks"], -e["id"]] }
    smallest = @expenses.min_by { |e| [e["amount_in_kopecks"], e["id"]] }
    puts "Кількість записів : #{count}"
    puts "Загальна сума     : #{format_money(total)} грн"
    puts "Середня витрата   : #{format_money(average)} грн"
    puts "Найбільша         : #{format_money(biggest['amount_in_kopecks'])} грн (id #{biggest['id']})"
    puts "Найменша          : #{format_money(smallest['amount_in_kopecks'])} грн (id #{smallest['id']})"

    puts "\nЗа категоріями:"
    puts "  #{'Категорія'.ljust(13)} #{'К-сть'.rjust(5)} #{'Сума, грн'.rjust(14)} #{'Частка'.rjust(8)}"
    CATEGORIES.each do |cat|
      items = @expenses.select { |e| e["category"] == cat }
      next if items.empty?

      sum = items.sum { |e| e["amount_in_kopecks"] }
      share = format("%.1f%%", sum * 100.0 / total)
      puts "  #{cat.ljust(13)} #{items.size.to_s.rjust(5)} #{format_money(sum).rjust(14)} #{share.rjust(8)}"
    end

    months = Hash.new(0)
    @expenses.each { |e| months[e["date"][0, 7]] += e["amount_in_kopecks"] }
    puts "\nЗа місяцями:"
    months.keys.sort.each { |m| puts "  #{m}  #{format_money(months[m]).rjust(14)} грн" }
  end

  def import_expenses
    puts "\n--- Імпорт з JSON (порожній ввід — скасувати) ---"
    text = ask("Шлях до JSON-файла: ")
    return puts("Імпорт скасовано.") if text.empty?

    src = File.expand_path(text.delete_prefix('"').delete_suffix('"').delete_prefix("'").delete_suffix("'"))
    begin
      content = read_text(src)
    rescue Errno::ENOENT
      return puts("Помилка: файл «#{src}» не знайдено.")
    rescue DataFileError => e
      return puts("Помилка: #{e.message}")
    end
    return puts("Помилка: файл порожній. Нічого не імпортовано.") if strip_all(content).empty?

    begin
      data = parse_json(content)
    rescue DataFileError => e
      return puts("Помилка: #{e.message}. Нічого не імпортовано.")
    end
    return puts("Помилка: корінь JSON має бути масивом записів. Нічого не імпортовано.") unless data.is_a?(Array)
    return puts("Файл містить порожній масив — імпортувати нічого.") if data.empty?

    valid = []
    problems = []
    data.each_with_index do |item, i|
      rec, errors = validate_record(item, id_required: false)
      if rec.nil?
        problems << "запис №#{i + 1}: #{errors.join('; ')}"
      else
        valid << rec
      end
    end

    puts format_problems("Некоректних записів: #{problems.size}", problems) unless problems.empty?
    return puts("Коректних записів немає. Нічого не імпортовано.") if valid.empty?

    if !problems.empty? &&
       !ask_yes_no("Імпортувати #{valid.size} коректних записів, пропустивши #{problems.size}?")
      return puts("Імпорт скасовано. Дані не змінено.")
    end

    used = @expenses.map { |e| e["id"] }
    incoming = valid.map { |r| r["id"] }.compact
    next_free = ((used + incoming).max || 0) + 1
    used = used.to_h { |i| [i, true] }
    reassigned = 0
    valid.each do |rec|
      if rec["id"].nil? || used[rec["id"]]
        rec["id"] = next_free
        next_free += 1
        reassigned += 1
      end
      used[rec["id"]] = true
    end

    return unless commit(@expenses + valid)

    msg = "Імпортовано записів: #{valid.size}"
    msg += ", пропущено: #{problems.size}" unless problems.empty?
    msg += ", нові id призначено: #{reassigned}" if reassigned.positive?
    puts "#{msg}."
  end

  MENU = <<~TEXT

    === Меню ===
    1. Додати витрату
    2. Переглянути всі витрати
    3. Фільтрувати за категорією та періодом
    4. Видалити витрату
    5. Статистика
    6. Імпортувати з JSON
    0. Вийти
  TEXT

  def run
    actions = {
      "1" => :add_expense, "2" => :list_all, "3" => :filter_expenses,
      "4" => :delete_expense, "5" => :show_stats, "6" => :import_expenses
    }
    puts "ExpenseTracker. Файл даних: #{@path}"
    puts "Завантажено записів: #{@expenses.size}"
    loop do
      puts MENU
      choice = ask("Ваш вибір: ")
      if choice == "0"
        puts "До побачення! Усі збережені дані на місці."
        return 0
      end
      action = actions[choice]
      if action.nil?
        puts "Помилка: невідома команда. Введіть число від 0 до 6."
        next
      end
      send(action)
    end
  rescue EOFError, Interrupt
    puts "\nЗавершення роботи. Усі підтверджені зміни вже збережено."
    0
  end
end

def main
  Encoding.default_external = Encoding::UTF_8
  $stdout.set_encoding(Encoding::UTF_8)
  path = ARGV[0] || DEFAULT_DATA_FILE
  begin
    expenses = load_expenses(path)
  rescue DataFileError => e
    puts "Не вдалося завантажити «#{path}»."
    puts e.message
    puts "Програму зупинено; файл не змінювався. Виправте або перемістіть його й запустіть знову."
    return 1
  end
  ExpenseTracker.new(path, expenses).run
end

exit(main) if $PROGRAM_NAME == __FILE__