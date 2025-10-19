require 'sqlite3'
require_relative '../lib/smart_eb/db'

RSpec.describe SmartEB::DB do
  let(:db) { SmartEB::DB.new }
  
  before(:each) do
    # Use in-memory database for testing
    allow(SmartEB::DB).to receive_message_chain(:const_get, :DB_PATH).and_return(':memory:')
    stub_const('SmartEB::DB::DB_PATH', ':memory:')
  end

  describe '#add_consumer' do
    it 'adds a new consumer successfully' do
      consumer_data = {
        name: 'John Doe',
        consumer_id: 'TEST001',
        address: '123 Test St',
        consumer_type: 'residential',
        meter_no: 'MTR001'
      }
      
      expect { db.add_consumer(consumer_data) }.not_to raise_error
    end
  end

  describe '#find_consumer_by_id' do
    before do
      db.add_consumer({
        name: 'Jane Smith',
        consumer_id: 'TEST002',
        address: '456 Test Ave',
        consumer_type: 'commercial',
        meter_no: 'MTR002'
      })
    end

    it 'finds existing consumer' do
      consumer = db.find_consumer_by_id('TEST002')
      
      expect(consumer).not_to be_nil
      expect(consumer['name']).to eq('Jane Smith')
      expect(consumer['consumer_id']).to eq('TEST002')
      expect(consumer['consumer_type']).to eq('commercial')
    end

    it 'returns nil for non-existent consumer' do
      consumer = db.find_consumer_by_id('NONEXISTENT')
      expect(consumer).to be_nil
    end
  end

  describe '#list_consumers' do
    it 'returns empty array when no consumers' do
      consumers = db.list_consumers
      expect(consumers).to be_empty
    end

    it 'returns all consumers' do
      db.add_consumer({
        name: 'Consumer 1',
        consumer_id: 'TEST003',
        address: '789 Test Rd',
        consumer_type: 'residential',
        meter_no: 'MTR003'
      })
      
      db.add_consumer({
        name: 'Consumer 2',
        consumer_id: 'TEST004',
        address: '321 Test Blvd',
        consumer_type: 'commercial',
        meter_no: 'MTR004'
      })

      consumers = db.list_consumers
      expect(consumers).to have(2).items
      expect(consumers.map { |c| c['name'] }).to include('Consumer 1', 'Consumer 2')
    end
  end

  describe '#update_consumer' do
    before do
      db.add_consumer({
        name: 'Update Test',
        consumer_id: 'TEST005',
        address: 'Old Address',
        consumer_type: 'residential',
        meter_no: 'MTR005'
      })
    end

    it 'updates consumer details' do
      db.update_consumer('TEST005', { name: 'Updated Name', address: 'New Address' })
      
      consumer = db.find_consumer_by_id('TEST005')
      expect(consumer['name']).to eq('Updated Name')
      expect(consumer['address']).to eq('New Address')
      expect(consumer['consumer_type']).to eq('residential')  # unchanged
    end
  end

  describe '#delete_consumer' do
    before do
      db.add_consumer({
        name: 'Delete Test',
        consumer_id: 'TEST006',
        address: 'Delete Address',
        consumer_type: 'residential',
        meter_no: 'MTR006'
      })
    end

    it 'deletes consumer successfully' do
      expect(db.find_consumer_by_id('TEST006')).not_to be_nil
      
      db.delete_consumer('TEST006')
      
      expect(db.find_consumer_by_id('TEST006')).to be_nil
    end
  end
end