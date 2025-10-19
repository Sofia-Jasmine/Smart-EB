require_relative 'lib/smart_eb/billing'

# Example usage: 275 units for residential consumer
billing = SmartEB::Billing.new(275, 'residential')
result = billing.calculate

puts "=== Smart EB Billing Calculation ==="
puts "Units consumed: 275"
puts "Consumer type: residential"
puts
puts "Breakdown:"
result[:breakdown].each do |slab|
  puts "  #{slab[:range]} units: #{slab[:units]} × ₹#{slab[:rate]} = ₹#{slab[:charge]}"
end
puts
puts "Energy charge: ₹#{result[:energy_charge]}"
puts "Fixed charge: ₹#{result[:fixed_charge]}"
puts "Total amount: ₹#{result[:total]}"