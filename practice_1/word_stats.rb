def word_stats(text)
  words = text.split
  return [0, "", 0] if words.empty?

  longest = words.max_by { |w| w.length }
  unique = words.map { |w| w.downcase }.uniq.size
  [words.size, longest, unique]
end

print "Введіть текст: "
text = gets.chomp
count, longest, unique = word_stats(text)
puts "#{count} слів, найдовше: #{longest}, унікальних: #{unique}"