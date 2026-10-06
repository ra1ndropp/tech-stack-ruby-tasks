def play_game
  number = rand(1..100)
  attempts = 0

  loop do
    print "Ваше число: "
    guess = gets.to_i
    attempts += 1

    if guess < number
      puts "більше"
    elsif guess > number
      puts "менше"
    else
      puts "вгадано! спроб: #{attempts}"
      break
    end
  end
end

play_game