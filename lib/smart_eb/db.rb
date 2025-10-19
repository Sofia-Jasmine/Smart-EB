require 'sqlite3'
require 'fileutils'

module SmartEB
  class DB
    DB_PATH = File.join(File.dirname(__FILE__), '..', '..', 'db', 'smart_eb.db')

    def initialize
      setup_database
    end

    # Ensures database file and consumers table exist
    def setup_database
      FileUtils.mkdir_p(File.dirname(DB_PATH))
      
      db = SQLite3::Database.new(DB_PATH)
      db.execute <<-SQL
        CREATE TABLE IF NOT EXISTS consumers (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          consumer_id TEXT UNIQUE NOT NULL,
          address TEXT,
          consumer_type TEXT DEFAULT 'residential',
          meter_no TEXT,
          billing_type TEXT DEFAULT 'postpaid',
          prepaid_balance REAL DEFAULT 0.0
        );
      SQL
      
      # Add new columns to existing table if they don't exist
      begin
        db.execute "ALTER TABLE consumers ADD COLUMN billing_type TEXT DEFAULT 'postpaid'"
      rescue SQLite3::SQLException
        # Column already exists
      end
      
      begin
        db.execute "ALTER TABLE consumers ADD COLUMN prepaid_balance REAL DEFAULT 0.0"
      rescue SQLite3::SQLException
        # Column already exists
      end
      
      db.close
    end

    # Inserts a new consumer record
    def add_consumer(attrs)
      db = SQLite3::Database.new(DB_PATH)
      db.execute(
        "INSERT INTO consumers (name, consumer_id, address, consumer_type, meter_no) VALUES (?, ?, ?, ?, ?)",
        [attrs[:name], attrs[:consumer_id], attrs[:address], attrs[:consumer_type], attrs[:meter_no]]
      )
      db.close
    end

    # Returns consumer record by consumer_id
    def find_consumer_by_id(consumer_id)
      db = SQLite3::Database.new(DB_PATH)
      db.results_as_hash = true
      result = db.execute("SELECT * FROM consumers WHERE consumer_id = ?", [consumer_id]).first
      db.close
      result
    end

    # Returns all consumer records
    def list_consumers
      db = SQLite3::Database.new(DB_PATH)
      db.results_as_hash = true
      results = db.execute("SELECT * FROM consumers")
      db.close
      results
    end

    # Updates consumer details by consumer_id
    def update_consumer(consumer_id, attrs)
      db = SQLite3::Database.new(DB_PATH)
      set_clause = attrs.keys.map { |key| "#{key} = ?" }.join(', ')
      values = attrs.values + [consumer_id]
      db.execute("UPDATE consumers SET #{set_clause} WHERE consumer_id = ?", values)
      db.close
    end

    # Deletes a consumer record by consumer_id
    def delete_consumer(consumer_id)
      db = SQLite3::Database.new(DB_PATH)
      db.execute("DELETE FROM consumers WHERE consumer_id = ?", [consumer_id])
      db.close
    end
    
    # Add prepaid balance to consumer
    def add_prepaid_balance(consumer_id, amount)
      db = SQLite3::Database.new(DB_PATH)
      db.execute(
        "UPDATE consumers SET prepaid_balance = prepaid_balance + ? WHERE consumer_id = ?",
        [amount, consumer_id]
      )
      db.close
    end
    
    # Deduct prepaid balance from consumer
    def deduct_prepaid_balance(consumer_id, amount)
      db = SQLite3::Database.new(DB_PATH)
      db.results_as_hash = true
      consumer = db.execute("SELECT prepaid_balance FROM consumers WHERE consumer_id = ?", [consumer_id]).first
      
      if consumer && consumer['prepaid_balance'] >= amount
        db.execute(
          "UPDATE consumers SET prepaid_balance = prepaid_balance - ? WHERE consumer_id = ?",
          [amount, consumer_id]
        )
        db.close
        true
      else
        db.close
        false
      end
    end
    
    # Get prepaid balance for consumer
    def get_prepaid_balance(consumer_id)
      db = SQLite3::Database.new(DB_PATH)
      db.results_as_hash = true
      result = db.execute("SELECT prepaid_balance FROM consumers WHERE consumer_id = ?", [consumer_id]).first
      db.close
      result ? result['prepaid_balance'] : 0.0
    end
  end
end