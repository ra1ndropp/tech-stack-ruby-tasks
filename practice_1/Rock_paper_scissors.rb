choices = ["камінь", "ножиці", "папір"]
beats = { "камінь" => "ножиці", "ножиці" => "папір", "папір" => "камінь" }

user_wins = 0
computer_wins = 0
draws = 0
rounds = 0

loop do
  print "камінь, ножиці, папір (або вихід): "
  user = gets.chomp.downcase

  break if user == "вихід"

  unless choices.include?(user)
    puts "Невірний вибір"
    next
  end

  computer = choices.sample
  puts "Вибір комп'ютера: #{computer}"
  rounds += 1

  if user == computer
    draws += 1
    puts "Нічия!"
  elsif beats[user] == computer
    user_wins += 1
    puts "Ви перемогли!"
  else
    computer_wins += 1
    puts "Комп'ютер переміг!"
  end

  puts "Ваші перемоги: #{user_wins}"
  puts "Перемоги комп'ютера: #{computer_wins}"
  puts "Нічиї: #{draws}"
  puts "Раундів: #{rounds}"
end