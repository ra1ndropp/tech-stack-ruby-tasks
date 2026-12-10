# frozen_string_literal: true

PAID = ->(order) { order[:status] == :paid }

build_discount_rule = lambda do |rate, condition|
  ->(order) { condition.call(order) ? rate : 0.0 }
end

DISCOUNT_OVER_1000   = build_discount_rule.call(0.10, ->(order) { order[:amount] > 1000 })
DISCOUNT_BOOKS       = build_discount_rule.call(0.05, ->(order) { order[:category] == :books })
DISCOUNT_ELECTRONICS = build_discount_rule.call(0.15, ->(order) { order[:category] == :electronics })

def filter_orders(orders, &condition)
  raise ArgumentError, 'filter_orders потребує блок з умовою' unless condition

  orders.select(&condition)
end

def apply_discount(order, rule)
  raise ArgumentError, 'rule має бути Lambda' unless rule.lambda?

  rate = rule.call(order)
  order.merge(amount: (order[:amount] * (1 - rate)).round(2))
end

def process_orders(orders, operation)
  raise ArgumentError, 'operation має бути Proc' unless operation.is_a?(Proc)

  orders.map { |order| operation.call(order) }
end

def calculate_statistics(orders)
  paid_orders = orders.select(&PAID)
  total = paid_orders.map { |order| order[:amount] }.reduce(0.0) { |sum, amount| sum + amount }

  {
    total_orders: orders.size,
    paid_orders: paid_orders.size,
    total_amount: total.round(2),
    average_amount: paid_orders.empty? ? 0.0 : (total / paid_orders.size).round(2)
  }
end

def money(value)
  format('%.2f', value)
end

ORDERS = [
  { id: 1, customer: 'Іван Петренко',  amount: 1500.0, status: :paid,      category: :electronics },
  { id: 2, customer: 'Марія Коваль',   amount: 300.0,  status: :paid,      category: :books },
  { id: 3, customer: 'Олег Шевченко',  amount: 1200.0, status: :pending,   category: :clothing },
  { id: 4, customer: 'Анна Мельник',   amount: 800.0,  status: :cancelled, category: :electronics },
  { id: 5, customer: 'Петро Бондар',   amount: 2500.0, status: :paid,      category: :books },
  { id: 6, customer: 'Софія Ткачук',   amount: 150.0,  status: :paid,      category: :clothing }
].map(&:freeze).freeze

DESCRIBE = proc do |order|
  "Замовлення ##{order[:id]} | #{order[:customer]} | #{money(order[:amount])} грн | " \
    "#{order[:status]} | #{order[:category]}"
end

PRINT_INFO = proc do |order|
  puts "  -> ##{order[:id]} #{order[:customer]}: #{money(order[:amount])} грн"
end

puts '1. Фільтрація'
paid = filter_orders(ORDERS, &PAID)
puts "Оплачені замовлення (id): #{paid.map { |o| o[:id] }.inspect}"

pricey_electronics = filter_orders(ORDERS) { |o| o[:category] == :electronics && o[:amount] > 1000 }
puts "Електроніка дорожче 1000 (id): #{pricey_electronics.map { |o| o[:id] }.inspect}"

puts "\n2. Знижки"
rules = {
  'понад 1000 -> 10%' => DISCOUNT_OVER_1000,
  'books -> 5%' => DISCOUNT_BOOKS,
  'electronics -> 15%' => DISCOUNT_ELECTRONICS
}
sample = ORDERS.first
rules.each do |title, rule|
  discounted = apply_discount(sample, rule)
  puts "Замовлення ##{sample[:id]}, правило «#{title}»: " \
         "#{money(sample[:amount])} -> #{money(discounted[:amount])}"
end
puts "Початкове замовлення не змінилось: #{money(sample[:amount])}"

puts "\n3. Обробка замовлень"
puts process_orders(ORDERS, DESCRIBE)
puts 'Виведення оплачених замовлень:'
process_orders(paid, PRINT_INFO)

puts "\n4. Статистика"
stats = calculate_statistics(ORDERS)
puts "Усього замовлень:   #{stats[:total_orders]}"
puts "Оплачених:          #{stats[:paid_orders]}"
puts "Загальна вартість:  #{money(stats[:total_amount])} грн"
puts "Середня вартість:   #{money(stats[:average_amount])} грн"