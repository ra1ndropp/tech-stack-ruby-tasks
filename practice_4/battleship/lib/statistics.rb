require "json"

module Battleship
  class Statistics
    attr_reader :wins, :losses

    def initialize(path)
      @path = path
      @wins = 0
      @losses = 0
      load
    end

    def record_win
      @wins += 1
      save
    end

    def record_loss
      @losses += 1
      save
    end

    def total
      @wins + @losses
    end

    def to_s
      percent = total.zero? ? 0 : (@wins * 100.0 / total).round(1)
      "Перемоги: #{@wins} | Поразки: #{@losses} | Ігор: #{total} | Відсоток перемог: #{percent}%"
    end

    private

    def load
      return unless File.exist?(@path)

      data = JSON.parse(File.read(@path))
      @wins = Integer(data["wins"])
      @losses = Integer(data["losses"])
    rescue JSON::ParserError, TypeError, ArgumentError, SystemCallError
      @wins = 0
      @losses = 0
    end

    def save
      File.write(@path, JSON.generate("wins" => @wins, "losses" => @losses))
    rescue SystemCallError
      puts "Не вдалося зберегти статистику."
    end
  end
end
