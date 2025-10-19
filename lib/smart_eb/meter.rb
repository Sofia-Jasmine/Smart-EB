require 'sqlite3'
require 'date'
require_relative 'db'
require_relative 'billing'

module SmartEB
  class Meter
    DB_PATH = File.join(File.dirname(__FILE__), '..', '..', 'db', 'smart_eb.db')

    def initialize
      setup_tables
    end

    # Creates meter_readings and bills tables if they don't exist
    def setup_tables
      db = SQLite3::Database.new(DB_PATH)
      
      # Create meter_readings table
      db.execute <<-SQL
        CREATE TABLE IF NOT EXISTS meter_readings (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          consumer_id TEXT NOT NULL,
          previous_reading INTEGER NOT NULL,
          current_reading INTEGER NOT NULL,
          reading_date TEXT NOT NULL
        );
      SQL

      # Create bills table
      db.execute <<-SQL
        CREATE TABLE IF NOT EXISTS bills (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          consumer_id TEXT NOT NULL,
          units INTEGER NOT NULL,
          energy_charge REAL NOT NULL,
          fixed_charge REAL NOT NULL,
          total REAL NOT NULL,
          bill_date TEXT NOT NULL
        );
      SQL
      
      db.close
    end

    # Adds meter reading and returns units consumed
    def add_reading(consumer_id, previous_reading, current_reading)
      raise ArgumentError, "Current reading must be greater than previous reading" if current_reading < previous_reading
      
      units = current_reading - previous_reading
      reading_date = Date.today.to_s
      
      db = SQLite3::Database.new(DB_PATH)
      db.execute(
        "INSERT INTO meter_readings (consumer_id, previous_reading, current_reading, reading_date) VALUES (?, ?, ?, ?)",
        [consumer_id, previous_reading, current_reading, reading_date]
      )
      db.close
      
      units
    end

    # Generates bill for consumer using latest meter reading
    def generate_bill(consumer_id)
      # Get consumer details
      db_instance = SmartEB::DB.new
      consumer = db_instance.find_consumer_by_id(consumer_id)
      raise ArgumentError, "Consumer not found" unless consumer
      
      # Get latest meter reading
      db = SQLite3::Database.new(DB_PATH)
      db.results_as_hash = true
      reading = db.execute(
        "SELECT * FROM meter_readings WHERE consumer_id = ? ORDER BY id DESC LIMIT 1",
        [consumer_id]
      ).first
      
      raise ArgumentError, "No meter readings found for consumer" unless reading
      
      units = reading['current_reading'] - reading['previous_reading']
      
      # Calculate bill using Billing class
      billing = SmartEB::Billing.new(units, consumer['consumer_type'])
      bill_details = billing.calculate
      
      billing_type = consumer['billing_type'] || 'postpaid'
      bill_status = 'pending'
      
      # Handle prepaid billing
      if billing_type == 'prepaid'
        current_balance = db_instance.get_prepaid_balance(consumer_id)
        if current_balance >= bill_details[:total]
          # Deduct from prepaid balance
          db_instance.deduct_prepaid_balance(consumer_id, bill_details[:total])
          bill_status = 'paid'
        else
          bill_status = 'insufficient_balance'
        end
      end
      
      # Save bill to database
      bill_date = Date.today.to_s
      db.execute(
        "INSERT INTO bills (consumer_id, units, energy_charge, fixed_charge, total, bill_date) VALUES (?, ?, ?, ?, ?, ?)",
        [consumer_id, units, bill_details[:energy_charge], bill_details[:fixed_charge], bill_details[:total], bill_date]
      )
      
      db.close
      
      # Return complete bill information
      {
        consumer_id: consumer_id,
        consumer_name: consumer['name'],
        consumer_type: consumer['consumer_type'],
        billing_type: billing_type,
        meter_no: consumer['meter_no'],
        previous_reading: reading['previous_reading'],
        current_reading: reading['current_reading'],
        units: units,
        energy_charge: bill_details[:energy_charge],
        fixed_charge: bill_details[:fixed_charge],
        total: bill_details[:total],
        breakdown: bill_details[:breakdown],
        bill_date: bill_date,
        bill_status: bill_status,
        prepaid_balance: billing_type == 'prepaid' ? db_instance.get_prepaid_balance(consumer_id) : nil
      }
    end

    # Gets all bills for a consumer
    def get_bills(consumer_id)
      db = SQLite3::Database.new(DB_PATH)
      db.results_as_hash = true
      bills = db.execute("SELECT * FROM bills WHERE consumer_id = ? ORDER BY id DESC", [consumer_id])
      db.close
      bills
    end
  end
end