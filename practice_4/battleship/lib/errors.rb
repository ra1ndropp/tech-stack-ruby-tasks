module Battleship
  class GameError < StandardError; end

  class InvalidCoordinateError < GameError
    def initialize(input = nil)
      super(input.nil? ? "Некоректні координати." : "Некоректні координати: \"#{input}\". Приклад правильного вводу: A5, j10.")
    end
  end

  class RepeatedShotError < GameError
    def initialize(label = nil)
      super(label.nil? ? "Ви вже стріляли в цю клітинку." : "Клітинка #{label} вже відома. Оберіть іншу.")
    end
  end

  class PlacementError < GameError; end
end
