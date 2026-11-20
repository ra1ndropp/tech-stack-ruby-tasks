# frozen_string_literal: true

require 'csv'

class InputError < StandardError; end

class FileFormatError < StandardError; end

GradeRecord = Struct.new(:name, :subject, :grade)

class GradeBook
  MIN_GRADE = 0
  MAX_GRADE = 100

  attr_reader :records

  def self.average(grades)
    return 0.0 if grades.empty?

    (grades.sum.to_f / grades.size).round(2)
  end

  def initialize
    @records = []
  end

  def empty?
    @records.empty?
  end

  def entries
    @records.each_with_index.map { |record, index| [index + 1, record] }
  end

  def search(query)
    entries.select { |_, record| record.name.downcase.include?(query.downcase) }
  end

  def add(name, subject, grade)
    record = build_record(name, subject, grade)
    record.name = canonical(:name, record.name)
    record.subject = canonical(:subject, record.subject)
    @records << record
    record
  end

  def update(number, grade)
    record = fetch(number)
    old_grade = record.grade
    record.grade = build_record(record.name, record.subject, grade).grade
    [record, old_grade]
  end

  def remove(number)
    record = fetch(number)
    @records.delete_if { |r| r.equal?(record) }
    record
  end

  def fetch(number)
    text = number.to_s.strip
    index = text.match?(/\A\d+\z/) ? text.to_i : 0
    unless index.between?(1, @records.size)
      raise InputError, "номер запису має бути цілим числом від 1 до #{@records.size}"
    end

    @records[index - 1]
  end

  def student_averages
    averages_by(:name)
  end

  def subject_averages
    averages_by(:subject)
  end

  def overall_average
    self.class.average(@records.map(&:grade))
  end

  def extremes
    averages = student_averages
    return nil if averages.empty?

    min, max = averages.values.minmax
    {
      highest: averages.select { |_, avg| avg == max },
      lowest: averages.select { |_, avg| avg == min }
    }
  end

  private

  def averages_by(field)
    @records.group_by(&field).transform_values { |recs| self.class.average(recs.map(&:grade)) }
  end

  def canonical(field, value)
    @records.map(&field).find { |existing| existing.casecmp?(value) } || value
  end

  def build_record(name, subject, grade)
    name = name.to_s.strip
    subject = subject.to_s.strip
    grade_text = grade.to_s.strip

    raise InputError, "ім'я не може бути порожнім" if name.empty?
    raise InputError, 'предмет не може бути порожнім' if subject.empty?

    GradeRecord.new(name, subject, parse_grade(grade_text))
  end

  def parse_grade(text)
    value = text.match?(/\A\d+(?:[.,]\d+)?\z/) ? text.tr(',', '.').to_f : nil
    unless value&.between?(MIN_GRADE, MAX_GRADE)
      raise InputError, "оцінка має бути числом від #{MIN_GRADE} до #{MAX_GRADE} (отримано: '#{text}')"
    end

    value == value.to_i ? value.to_i : value
  end
end

module CsvStorage
  HEADERS = %w[name subject grade].freeze
  LoadResult = Struct.new(:book, :warnings)

  module_function

  def load(path)
    book = GradeBook.new
    unless File.exist?(path)
      return LoadResult.new(book, ["Файл '#{path}' не знайдено. Його буде створено під час першого збереження."])
    end

    rows = read_rows(path)
    return LoadResult.new(book, ["Файл '#{path}' порожній."]) if rows.all?(&:empty?)

    header = rows.shift
    columns = header_columns(header)
    warnings = []

    rows.each_with_index do |row, index|
      next if row.empty?

      begin
        if row.drop(header.size).any? { |value| !value.to_s.strip.empty? }
          raise InputError, "забагато значень у рядку (колонок у заголовку: #{header.size})"
        end

        book.add(*columns.map { |column| row[column] })
      rescue InputError => e
        warnings << "рядок #{index + 2} пропущено: #{e.message}"
      end
    end

    unless warnings.empty?
      warnings << 'Пропущені рядки буде видалено з файлу при наступному збереженні змін.'
    end
    warnings << "Файл '#{path}' не містить жодної оцінки." if book.empty? && warnings.empty?

    LoadResult.new(book, warnings)
  end

  def save(path, records)
    temp_path = "#{path}.tmp"
    CSV.open(temp_path, 'w', encoding: 'UTF-8') do |csv|
      csv << HEADERS
      records.each { |r| csv << [r.name, r.subject, r.grade] }
    end
    File.rename(temp_path, path)
  rescue SystemCallError
    File.delete(temp_path) if File.exist?(temp_path)
    raise
  end

  def read_rows(path)
    CSV.read(path, encoding: 'bom|utf-8')
  rescue CSV::MalformedCSVError, EncodingError, ArgumentError => e
    raise FileFormatError, "файл пошкоджений або має некоректний формат CSV (#{e.message})"
  end

  def header_columns(header)
    names = header.map { |h| h.to_s.strip.downcase }
    missing = HEADERS - names
    unless missing.empty?
      raise FileFormatError, "у заголовку відсутні колонки: #{missing.join(', ')} " \
        "(очікується: #{HEADERS.join(',')})"
    end

    HEADERS.map { |h| names.index(h) }
  end
end

module Formatter
  module_function

  def number(value)
    format('%.2f', value)
  end

  def averages(hash)
    hash.map { |label, avg| "  #{label}: #{number(avg)}" }
  end

  def extreme(hash)
    hash.map { |name, avg| "#{name} (#{number(avg)})" }.join(', ')
  end
end

module ReportBuilder
  TITLE = '=== Статистичний звіт успішності студентів ==='

  module_function

  def build(book)
    header = [TITLE, "Дата формування: #{Time.now.strftime('%Y-%m-%d %H:%M')}", '']
    return "#{(header + ['Дані відсутні.']).join("\n")}\n" if book.empty?

    averages = book.student_averages
    extremes = book.extremes

    lines = header + [
      "Кількість студентів: #{averages.size}",
      "Кількість оцінок: #{book.records.size}",
      "Загальний середній бал: #{Formatter.number(book.overall_average)}",
      '',
      'Середній бал студентів:',
      *Formatter.averages(averages),
      '',
      "Найвищий середній бал: #{Formatter.extreme(extremes[:highest])}",
      "Найнижчий середній бал: #{Formatter.extreme(extremes[:lowest])}",
      '',
      'Середній бал за предметами:',
      *Formatter.averages(book.subject_averages)
    ]
    "#{lines.join("\n")}\n"
  end
end

class ConsoleApp
  REPORT_NAME = 'report.txt'
  NO_DATA = 'Дані відсутні.'

  ACTIONS = {
    '1' => ['Показати всіх студентів та їхні оцінки', :show_all],
    '2' => ['Середній бал кожного студента', :show_student_averages],
    '3' => ['Студенти з найвищим та найнижчим середнім балом', :show_extremes],
    '4' => ['Середній бал за кожним предметом', :show_subject_averages],
    '5' => ['Пошук студента за іменем', :search_student],
    '6' => ['Додати оцінку', :add_grade],
    '7' => ['Редагувати оцінку (за номером запису)', :edit_grade],
    '8' => ['Видалити оцінку (за номером запису)', :delete_grade],
    '9' => ["Зберегти статистичний звіт у #{REPORT_NAME}", :save_report]
  }.freeze

  def initialize(csv_path)
    @csv_path = csv_path
    @report_path = File.join(File.dirname(csv_path), REPORT_NAME)
    @book = GradeBook.new
  end

  def run
    STDIN.set_encoding(Encoding::UTF_8)
    load_data

    loop do
      print_menu
      choice = ask('Ваш вибір: ')
      break if choice == '0'

      execute(choice)
    end
    puts 'До побачення!'
  rescue EOFError, Interrupt
    puts "\nРоботу завершено."
  end

  private

  def load_data
    result = CsvStorage.load(@csv_path)
    @book = result.book
    result.warnings.each { |warning| puts "Увага: #{warning}" }
    puts "Завантажено оцінок: #{@book.records.size}"
  rescue FileFormatError, SystemCallError => e
    abort("Помилка читання файлу '#{@csv_path}': #{e.message}")
  end

  def print_menu
    puts "\n=== Аналіз успішності студентів ==="
    ACTIONS.each { |key, (label, _)| puts "#{key}. #{label}" }
    puts '0. Вихід'
  end

  def execute(choice)
    _label, action = ACTIONS[choice]
    return puts('Невідомий пункт меню, спробуйте ще раз.') unless action

    send(action)
  rescue InputError => e
    puts "Помилка: #{e.message}"
  end

  def ask(prompt)
    print prompt
    STDOUT.flush
    answer = STDIN.gets
    raise EOFError, 'вхідний потік закрито' if answer.nil?

    answer.strip
  end

  def confirm?(question)
    %w[y yes т так].include?(ask("#{question} (т/н): ").downcase)
  end

  def with_data
    return puts(NO_DATA) if @book.empty?

    yield
  end

  def print_entries(entries, with_average: false)
    entries.group_by { |_, record| record.name }.each do |name, group|
      average = ''
      if with_average
        average = " — середній бал: #{Formatter.number(GradeBook.average(group.map { |_, r| r.grade }))}"
      end

      puts "#{name}#{average}"
      group.each { |number, record| puts "  [#{number}] #{record.subject}: #{record.grade}" }
    end
  end

  def show_all
    with_data { print_entries(@book.entries) }
  end

  def show_student_averages
    with_data { puts Formatter.averages(@book.student_averages) }
  end

  def show_extremes
    with_data do
      extremes = @book.extremes
      puts "Найвищий середній бал: #{Formatter.extreme(extremes[:highest])}"
      puts "Найнижчий середній бал: #{Formatter.extreme(extremes[:lowest])}"
    end
  end

  def show_subject_averages
    with_data { puts Formatter.averages(@book.subject_averages) }
  end

  def search_student
    query = ask("Введіть ім'я студента (або його частину): ")
    raise InputError, "ім'я не може бути порожнім" if query.empty?

    found = @book.search(query)
    return puts("Студентів за запитом '#{query}' не знайдено.") if found.empty?

    print_entries(found, with_average: true)
  end

  def add_grade
    record = @book.add(ask("Ім'я студента: "), ask('Предмет: '), ask("Оцінка (#{GradeBook::MIN_GRADE}-#{GradeBook::MAX_GRADE}): "))
    puts "Додано: #{record.name}, #{record.subject}: #{record.grade}"
    save_changes
  end

  def edit_grade
    with_data do
      print_entries(@book.entries)
      number = ask('Номер запису для редагування: ')
      @book.fetch(number)
      record, old_grade = @book.update(number, ask("Нова оцінка (#{GradeBook::MIN_GRADE}-#{GradeBook::MAX_GRADE}): "))
      puts "Оновлено: #{record.name}, #{record.subject}: #{old_grade} -> #{record.grade}"
      save_changes
    end
  end

  def delete_grade
    with_data do
      print_entries(@book.entries)
      number = ask('Номер запису для видалення: ')
      record = @book.fetch(number)
      unless confirm?("Видалити запис: #{record.name}, #{record.subject}: #{record.grade}?")
        puts 'Видалення скасовано.'
        next
      end

      @book.remove(number)
      puts 'Оцінку видалено.'
      save_changes
    end
  end

  def save_changes
    CsvStorage.save(@csv_path, @book.records)
    puts "Зміни збережено у '#{@csv_path}'."
  rescue SystemCallError => e
    puts "Помилка: не вдалося зберегти файл (#{e.message}). Зміни є лише в пам'яті."
  end

  def save_report
    File.write(@report_path, ReportBuilder.build(@book), encoding: 'UTF-8')
    puts "Звіт збережено у '#{@report_path}'."
  rescue SystemCallError => e
    puts "Помилка: не вдалося зберегти звіт (#{e.message})."
  end
end

csv_path = ARGV.first || File.join(__dir__, 'students.csv')
ConsoleApp.new(csv_path).run