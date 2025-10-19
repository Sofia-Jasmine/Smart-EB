require_relative 'lib/smart_eb/db'
require_relative 'lib/smart_eb/meter'

# Initialize database and meter
db = SmartEB::DB.new
meter = SmartEB::Meter.new

# First, add a consumer if not exists
begin
  consumer_data = {
    name: "Jane Smith",
    consumer_id: "EB003",
    address: "789 Oak Street, City",
    consumer_type: "residential",
    meter_no: "MTR003"
  }
  db.add_consumer(consumer_data)
  puts "Consumer added: #{consumer_data[:name]} (ID: #{consumer_data[:consumer_id]})"
rescue SQLite3::ConstraintException
  puts "Consumer EB003 already exists"
end

puts

# Example 1: Adding a meter reading
puts "=== Adding Meter Reading ==="
consumer_id = "EB003"
previous_reading = 1200
current_reading = 1375

begin
  units = meter.add_reading(consumer_id, previous_reading, current_reading)
  puts "Meter reading added for consumer #{consumer_id}"
  puts "Previous reading: #{previous_reading}"
  puts "Current reading: #{current_reading}"
  puts "Units consumed: #{units}"
rescue ArgumentError => e
  puts "Error: #{e.message}"
end

puts

# Example 2: Generating and printing a bill
puts "=== Generating Bill ==="
begin
  bill = meter.generate_bill(consumer_id)
  
  puts "ELECTRICITY BILL"
  puts "=" * 40
  puts "Consumer ID: #{bill[:consumer_id]}"
  puts "Consumer Name: #{bill[:consumer_name]}"
  puts "Consumer Type: #{bill[:consumer_type]}"
  puts "Meter No: #{bill[:meter_no]}"
  puts "Bill Date: #{bill[:bill_date]}"
  puts
  puts "METER READINGS:"
  puts "Previous Reading: #{bill[:previous_reading]}"
  puts "Current Reading: #{bill[:current_reading]}"
  puts "Units Consumed: #{bill[:units]}"
  puts
  puts "CHARGES BREAKDOWN:"
  bill[:breakdown].each do |slab|
    puts "  #{slab[:range]} units: #{slab[:units]} × ₹#{slab[:rate]} = ₹#{slab[:charge]}"
  end
  puts
  puts "Energy Charge: ₹#{bill[:energy_charge]}"
  puts "Fixed Charge: ₹#{bill[:fixed_charge]}"
  puts "TOTAL AMOUNT: ₹#{bill[:total]}"
  puts "=" * 40
rescue ArgumentError => e
  puts "Error: #{e.message}"
end