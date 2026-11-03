require_relative "lib/battleship"

STATS_PATH = File.join(__dir__, "stats.json")

begin
  statistics = Battleship::Statistics.new(STATS_PATH)
  Battleship::Menu.new(statistics).run
rescue Interrupt
  puts "\nПрограму завершено користувачем."
rescue StandardError => e
  puts "Непередбачена помилка: #{e.message}"
end
