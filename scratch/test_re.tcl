puts "Result with \\b: [regexp -all -inline -indices {\b[A-Za-z]{2,}\b} "hello world"]"
puts "Result with \\y: [regexp -all -inline -indices {\y[A-Za-z]{2,}\y} "hello world"]"
puts "Result with no bounds: [regexp -all -inline -indices {[A-Za-z]{2,}} "hello world"]"
