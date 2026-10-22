class Truck
  def deliver = puts "Доставка по суші"
end

class Ship
  def deliver = puts "Доставка морем"
end

class Logistics
  def create_transport
    raise NotImplementedError
  end

  def plan_delivery
    create_transport.deliver
  end
end

class RoadLogistics < Logistics
  def create_transport = Truck.new
end

class SeaLogistics < Logistics
  def create_transport = Ship.new
end

RoadLogistics.new.plan_delivery   # Доставка по суші
SeaLogistics.new.plan_delivery    # Доставка морем