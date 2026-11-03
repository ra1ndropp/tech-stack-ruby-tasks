module Battleship
  class Board
    SIZE = 10
    FLEET = [4, 3, 3, 2, 2, 2, 1, 1, 1, 1].freeze
    MAX_ATTEMPTS = 500

    ShotResult = Struct.new(:status, :ship) do
      def hit?
        status != :miss
      end

      def sunk?
        status == :sunk
      end
    end

    attr_reader :ships

    def initialize
      @ships = []
      @shots = {}
    end

    def self.inside?(row, col)
      row.between?(0, SIZE - 1) && col.between?(0, SIZE - 1)
    end

    def place_fleet_randomly
      MAX_ATTEMPTS.times do
        @ships = []
        return @ships if try_place_fleet
      end
      raise PlacementError, "Не вдалося розмістити кораблі."
    end

    def shoot(row, col)
      raise InvalidCoordinateError unless Board.inside?(row, col)
      raise RepeatedShotError.new(CoordinateParser.label(row, col)) if shot_at?(row, col)

      ship = ship_at(row, col)
      if ship.nil?
        @shots[[row, col]] = :miss
        return ShotResult.new(:miss, nil)
      end

      ship.hit!(row, col)
      @shots[[row, col]] = :hit
      return ShotResult.new(:hit, ship) unless ship.sunk?

      mark_surroundings(ship)
      ShotResult.new(:sunk, ship)
    end

    def shot_at?(row, col)
      @shots.key?([row, col])
    end

    def ship_at(row, col)
      @ships.find { |ship| ship.occupies?(row, col) }
    end

    def all_sunk?
      !@ships.empty? && @ships.all?(&:sunk?)
    end

    def ships_left
      @ships.count { |ship| !ship.sunk? }
    end

    def cell_state(row, col, reveal_ships:)
      case @shots[[row, col]]
      when :hit then :hit
      when :miss then :miss
      else
        reveal_ships && ship_at(row, col) ? :ship : :unknown
      end
    end

    private

    def try_place_fleet
      FLEET.each do |size|
        ship = random_ship(size)
        return false unless ship

        @ships << ship
      end
      true
    end

    def random_ship(size)
      MAX_ATTEMPTS.times do
        horizontal = rand(2).zero?
        row = rand(SIZE)
        col = rand(SIZE)
        cells = Array.new(size) { |i| horizontal ? [row, col + i] : [row + i, col] }
        return Ship.new(cells) if free_area?(cells)
      end
      nil
    end

    def free_area?(cells)
      cells.all? do |row, col|
        next false unless Board.inside?(row, col)

        neighbours(row, col, diagonal: true, include_self: true).none? do |r, c|
          ship_at(r, c)
        end
      end
    end

    def mark_surroundings(ship)
      ship.cells.each do |row, col|
        neighbours(row, col, diagonal: true).each do |r, c|
          @shots[[r, c]] ||= :miss
        end
      end
    end

    def neighbours(row, col, diagonal:, include_self: false)
      result = []
      (-1..1).each do |dr|
        (-1..1).each do |dc|
          next if dr.zero? && dc.zero? && !include_self
          next if !diagonal && !dr.zero? && !dc.zero?

          r = row + dr
          c = col + dc
          result << [r, c] if Board.inside?(r, c)
        end
      end
      result
    end
  end
end
