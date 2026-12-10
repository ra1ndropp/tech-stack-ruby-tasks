# frozen_string_literal: true

def create_rate_limiter(limit)
  count = 0
  lambda do |_payload = nil|
    next false if count >= limit

    count += 1
    true
  end
end

class EventBus
  Subscriber = Struct.new(:id, :handler)

  RATE_LIMITER_FACTORY = method(:create_rate_limiter)

  STAT_KEYS = %i[published handled errors rejected].freeze

  def initialize
    @subscribers = Hash.new { |hash, event| hash[event] = [] }
    @filters = Hash.new { |hash, event| hash[event] = [] }
    @middlewares = []
    @error_handler = nil
    @journal = []
    @last_id = 0
  end

  def subscribe(event, &block)
    raise ArgumentError, 'subscribe потребує блок-обробник' unless block

    @last_id += 1
    @subscribers[event] << Subscriber.new(@last_id, block)
    @last_id
  end

  def unsubscribe(event, id)
    !@subscribers.fetch(event, []).reject! { |subscriber| subscriber.id == id }.nil?
  end

  def use(middleware)
    ensure_callable!(middleware, 'middleware')
    @middlewares << middleware
    self
  end

  def add_filter(event, predicate)
    ensure_callable!(predicate, 'predicate')
    @filters[event] << predicate
    self
  end

  def on_error(&block)
    raise ArgumentError, 'on_error потребує блок' unless block

    @error_handler = block
    self
  end

  def create_rate_limiter(limit)
    RATE_LIMITER_FACTORY.call(limit)
  end

  def publish(event, payload = nil)
    delivered = false

    terminal = lambda do |final_payload|
      next unless passes_filters?(event, final_payload)

      delivered = true
      @journal << :published
      dispatch(event, final_payload)
    end

    begin
      build_chain(terminal).call(payload)
    rescue StandardError => e
      report_error(event, e, nil)
    end

    @journal << :rejected unless delivered
    delivered
  end

  def stats
    counts = @journal.tally
    STAT_KEYS.to_h { |key| [key, counts.fetch(key, 0)] }
  end

  private

  def ensure_callable!(object, name)
    raise ArgumentError, "#{name} має відповідати на call (Proc/Lambda)" unless object.respond_to?(:call)
  end

  def passes_filters?(event, payload)
    @filters.fetch(event, []).all? { |filter| filter.call(payload) }
  end

  def build_chain(terminal)
    @middlewares.reverse.reduce(terminal) do |next_handler, middleware|
      ->(payload) { middleware.call(payload, next_handler) }
    end
  end

  def dispatch(event, payload)
    @subscribers.fetch(event, []).dup.each do |subscriber|
      subscriber.handler.call(payload)
      @journal << :handled
    rescue StandardError => e
      report_error(event, e, subscriber.id)
    end
  end

  def report_error(event, error, subscriber_id)
    @journal << :errors
    @error_handler&.call(event, error, subscriber_id)
  rescue StandardError => e
    warn "EventBus: помилка всередині обробника помилок: #{e.message}"
  end
end

bus = EventBus.new

logger_mw = lambda do |payload, next_handler|
  puts "  [middleware 1] отримано: #{payload}"
  next_handler.call(payload)
end

enrich_mw = proc do |payload, next_handler|
  next_handler.call(payload.merge(source: 'web'))
end

blocker_mw = lambda do |payload, next_handler|
  if payload[:blocked]
    puts '  [middleware 3] подію зупинено'
    return
  end
  next_handler.call(payload)
end

bus.use(logger_mw).use(enrich_mw).use(blocker_mw)

bus.add_filter(:order_created, ->(payload) { payload[:amount].to_i.positive? })
bus.add_filter(:order_created, create_rate_limiter(3))

bus.on_error do |event, error, subscriber_id|
  puts "  [on_error] подія=#{event}, підписник=#{subscriber_id}: #{error.message}"
end

handler_a = bus.subscribe(:order_created) { |payload| puts "  [обробник A] замовлення ##{payload[:id]} (#{payload[:source]})" }
bus.subscribe(:order_created) { |_payload| raise 'збій в обробнику B' }
bus.subscribe(:order_created) { |payload| puts "  [обробник C] сума: #{payload[:amount]}" }

puts '1. Нормальна публікація (A, B з помилкою, C):'
bus.publish(:order_created, { id: 1, amount: 100 })

puts '2. Фільтр відхиляє подію (amount = 0):'
bus.publish(:order_created, { id: 2, amount: 0 })

puts "3. Видаляємо обробник A: #{bus.unsubscribe(:order_created, handler_a)}"
puts '   Подію зупиняє middleware (слот ліміту не витрачається):'
bus.publish(:order_created, { id: 3, amount: 50, blocked: true })

puts '4. Публікація без обробника A:'
bus.publish(:order_created, { id: 4, amount: 70 })

puts '5. Ще одна публікація (це третя доставлена подія):'
bus.publish(:order_created, { id: 5, amount: 80 })

puts '6. Rate limiter вичерпано (ліміт 3):'
bus.publish(:order_created, { id: 6, amount: 90 })

puts "\nСтатистика: #{bus.stats}"