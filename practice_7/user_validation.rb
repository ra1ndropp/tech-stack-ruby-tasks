# frozen_string_literal: true

def create_min_length_validator(length, message: nil)
  error = message || "Довжина повинна бути не менше #{length} символів"
  ->(value) { value.is_a?(String) && value.length >= length ? nil : error }
end

EMAIL_FORMAT = /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/

NAME_RULE = lambda do |value|
  value.is_a?(String) && value.length.between?(3, 30) ? nil : "Ім'я повинно містити від 3 до 30 символів"
end

AGE_RULE = lambda do |value|
  value.is_a?(Integer) && value.between?(18, 100) ? nil : 'Вік повинен бути від 18 до 100'
end

EMAIL_RULE = lambda do |value|
  value.is_a?(String) && value.match?(EMAIL_FORMAT) ? nil : 'Некоректний email'
end

PASSWORD_MIN_LENGTH = create_min_length_validator(8, message: 'Пароль повинен містити мінімум 8 символів')

PASSWORD_RULE = lambda do |value|
  [
    PASSWORD_MIN_LENGTH.call(value),
    (value.is_a?(String) && value.match?(/\d/) ? nil : 'Пароль повинен містити хоча б одну цифру'),
    (value.is_a?(String) && value.match?(/\p{Lu}/) ? nil : 'Пароль повинен містити хоча б одну велику літеру')
  ].compact
end

PARENT_EMAIL_RULE = lambda do |value|
  return 'Для користувачів молодше 21 року поле parent_email є обов\'язковим' if value.to_s.strip.empty?

  EMAIL_RULE.call(value)
end

def create_conditional_validator(condition, rule)
  ->(value, user = nil) { user && condition.call(user) ? rule.call(value) : nil }
end

UNDER_21 = ->(user) { user[:age].is_a?(Integer) && user[:age] < 21 }

VALIDATORS = {
  name: [NAME_RULE],
  age: [AGE_RULE],
  email: [EMAIL_RULE],
  password: [PASSWORD_RULE],
  parent_email: [create_conditional_validator(UNDER_21, PARENT_EMAIL_RULE)]
}.freeze

def validate(value, rules, user = nil)
  rules.flat_map do |rule|
    result = rule.arity == 1 ? rule.call(value) : rule.call(value, user)
    Array(result)
  end
end

def validate_user(user, validators)
  validators.to_h { |field, rules| [field, validate(user[field], rules, user)] }
end

def process_users(users)
  raise ArgumentError, 'process_users потребує блок' unless block_given?

  users.each { |user| yield user }
end

FIELD_REPORT = proc do |field, messages|
  messages.empty? ? "  [OK]      #{field}" : "  [ПОМИЛКА] #{field}: #{messages.join('; ')}"
end

USERS = [
  { name: 'Олена Коваль', age: 25, email: 'olena@example.com', password: 'Secret123' },
  { name: 'Al', age: 17, email: 'al-at-example.com', password: 'short' },
  { name: 'Максим', age: 19, email: 'max@example.com', password: 'Password1' },
  { name: 'Дарина', age: 20, email: 'daryna@example.com', password: 'Strong9Pass',
    parent_email: 'parent@example.com' },
  { name: 'Іван', age: 'abc', email: 'ivan@', password: 'nodigitsHERE' }
].map(&:freeze).freeze

process_users(USERS) do |user|
  errors = validate_user(user, VALIDATORS)
  valid = errors.values.all?(&:empty?)

  puts "Користувач: #{user[:name]} (вік: #{user[:age]}) — #{valid ? 'дані коректні' : 'знайдено помилки'}"
  puts errors.map(&FIELD_REPORT)
  puts
end