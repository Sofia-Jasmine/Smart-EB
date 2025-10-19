require_relative 'lib/smart_eb/db'

# Initialize database
db = SmartEB::DB.new

# Example 1: Adding a consumer
puts "=== Adding Consumer ==="
consumer_data = {
  name: "John Doe",
  consumer_id: "EB001",
  address: "123 Main Street, City",
  consumer_type: "residential",
  meter_no: "MTR001"
}

db.add_consumer(consumer_data)
puts "Consumer added: #{consumer_data[:name]} (ID: #{consumer_data[:consumer_id]})"

# Add another consumer
consumer_data2 = {
  name: "ABC Corporation",
  consumer_id: "EB002", 
  address: "456 Business Ave, City",
  consumer_type: "commercial",
  meter_no: "MTR002"
}

db.add_consumer(consumer_data2)
puts "Consumer added: #{consumer_data2[:name]} (ID: #{consumer_data2[:consumer_id]})"

puts

# Example 2: Listing all consumers
puts "=== All Consumers ==="
consumers = db.list_consumers

consumers.each do |consumer|
  puts "ID: #{consumer['consumer_id']}"
  puts "Name: #{consumer['name']}"
  puts "Type: #{consumer['consumer_type']}"
  puts "Address: #{consumer['address']}"
  puts "Meter No: #{consumer['meter_no']}"
  puts "---"
end

puts "Total consumers: #{consumers.length}"