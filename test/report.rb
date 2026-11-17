require "csv"
require "json"
require "fileutils"

CSV_PATH    = File.join(__dir__, "data", "students.csv")
OUTPUT_DIR  = File.join(__dir__, "output")
OUTPUT_PATH = File.join(OUTPUT_DIR, "report.json")

MIN_SCORE     = 0
MAX_SCORE     = 100
PASSING_SCORE = 60

def parse_score(raw)
  score = Integer(raw, 10)
  unless score.between?(MIN_SCORE, MAX_SCORE)
    raise ArgumentError, "бал поза діапазоном #{MIN_SCORE}..#{MAX_SCORE}: #{score}"
  end

  score
end

def read_scores(path)
  scores = []
  invalid_rows = []
  total = 0

  CSV.foreach(path, headers: true).with_index(1) do |row, number|
    total += 1
    begin
      scores << parse_score(row["score"])
    rescue ArgumentError, TypeError
      invalid_rows << number
    end
  end

  [total, scores, invalid_rows]
end

def build_report(total, scores, invalid_rows)
  average = scores.empty? ? 0.0 : (scores.sum.to_f / scores.size).round(1)

  {
    total: total,
    valid: scores.size,
    invalid_rows: invalid_rows,
    average: average,
    passed: scores.count { |s| s >= PASSING_SCORE }
  }
end

def main
  total, scores, invalid_rows = read_scores(CSV_PATH)
  report = build_report(total, scores, invalid_rows)

  FileUtils.mkdir_p(OUTPUT_DIR)
  File.write(OUTPUT_PATH, JSON.pretty_generate(report))

  puts "Звіт збережено: #{OUTPUT_PATH}"
rescue Errno::ENOENT
  warn "Помилка: файл не знайдено: #{CSV_PATH}"
  exit 1
rescue CSV::MalformedCSVError => e
  warn "Помилка: некоректний CSV: #{e.message}"
  exit 1
end

main
