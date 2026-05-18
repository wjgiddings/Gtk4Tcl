puts "Result alpha: [regexp -all -inline -indices {\y[[:alpha:]']{2,}\y} "hello world"]"
puts "Result a-z: [regexp -all -inline -indices {\y[a-zA-Z']{2,}\y} "hello world"]"
