require 'sqlite3'
require_relative '../lib/smart_eb/meter'
require_relative '../lib/smart_eb/db'

RSpec.describe SmartEB::Meter do
  let(:meter) { SmartEB::Meter.new }
  let(:db) { SmartEB::DB.new }
  
  before(:each) do
    # Use in-memory database for testing
    allow(SmartEB::Meter).to receive_message_chain(:const_get, :DB_PATH).and_return(':memory:')
    stub_const('SmartEB::Meter::DB_PATH', ':memory:')
    stub_const('SmartEB::DB::DB_PATH', ':memory:')
    
    # Add test consumer
    db.add_consumer({
      name: 'Test Consumer',
      consumer_id: 'METER001',
      address: 'Test Address',
      consumer_type: 'residential',
      meter_no: 'MTR001'
    })
  end

  describe '#add_reading' do
    it 'adds meter reading and returns correct units' do
      units = meter.add_reading('METER001', 1200, 1375)
      expect(units).to eq(175)
    end

    it 'raises error when current reading is less than previous' do
      expect {
        meter.add_reading('METER001', 1375, 1200)
      }.to raise_error(ArgumentError, 'Current reading must be greater than previous reading')
    end

    it 'allows same reading values (zero consumption)' do
      units = meter.add_reading('METER001', 1200, 1200)
      expect(units).to eq(0)
    end
  end

  describe '#generate_bill' do
    context 'with valid meter reading' do
      before do
        meter.add_reading('METER001', 1200, 1375)
      end

      it 'generates bill with correct details' do
        bill = meter.generate_bill('METER001')
        
        expect(bill[:consumer_id]).to eq('METER001')
        expect(bill[:consumer_name]).to eq('Test Consumer')
        expect(bill[:consumer_type]).to eq('residential')
        expect(bill[:previous_reading]).to eq(1200)
        expect(bill[:current_reading]).to eq(1375)
        expect(bill[:units]).to eq(175)
        expect(bill[:energy_charge]).to eq(637.5)  # (100 × 3.0) + (75 × 4.5)
        expect(bill[:fixed_charge]).to eq(50)
        expect(bill[:total]).to eq(687.5)
      end

      it 'includes breakdown details' do
        bill = meter.generate_bill('METER001')
        
        expect(bill[:breakdown]).to have(2).items
        expect(bill[:breakdown][0][:range]).to eq('0-100')
        expect(bill[:breakdown][0][:units]).to eq(100)
        expect(bill[:breakdown][0][:charge]).to eq(300.0)
        
        expect(bill[:breakdown][1][:range]).to eq('101-200')
        expect(bill[:breakdown][1][:units]).to eq(75)
        expect(bill[:breakdown][1][:charge]).to eq(337.5)
      end

      it 'saves bill to database' do
        bill = meter.generate_bill('METER001')
        bills = meter.get_bills('METER001')
        
        expect(bills).to have(1).item
        expect(bills.first['consumer_id']).to eq('METER001')
        expect(bills.first['units']).to eq(175)
        expect(bills.first['total']).to eq(687.5)
      end
    end

    context 'with commercial consumer' do
      before do
        db.add_consumer({
          name: 'Commercial Test',
          consumer_id: 'METER002',
          address: 'Commercial Address',
          consumer_type: 'commercial',
          meter_no: 'MTR002'
        })
        meter.add_reading('METER002', 1000, 1275)
      end

      it 'applies commercial fixed charge' do
        bill = meter.generate_bill('METER002')
        
        expect(bill[:units]).to eq(275)
        expect(bill[:energy_charge]).to eq(1200.0)  # (100 × 3.0) + (100 × 4.5) + (75 × 6.0)
        expect(bill[:fixed_charge]).to eq(100)  # Commercial rate
        expect(bill[:total]).to eq(1300.0)
      end
    end

    context 'with invalid consumer' do
      it 'raises error for non-existent consumer' do
        expect {
          meter.generate_bill('NONEXISTENT')
        }.to raise_error(ArgumentError, 'Consumer not found')
      end

      it 'raises error when no meter readings exist' do
        db.add_consumer({
          name: 'No Reading Consumer',
          consumer_id: 'METER003',
          address: 'No Reading Address',
          consumer_type: 'residential',
          meter_no: 'MTR003'
        })

        expect {
          meter.generate_bill('METER003')
        }.to raise_error(ArgumentError, 'No meter readings found for consumer')
      end
    end
  end

  describe '#get_bills' do
    before do
      meter.add_reading('METER001', 1200, 1375)
      meter.generate_bill('METER001')
      
      meter.add_reading('METER001', 1375, 1500)
      meter.generate_bill('METER001')
    end

    it 'returns all bills for consumer in descending order' do
      bills = meter.get_bills('METER001')
      
      expect(bills).to have(2).items
      expect(bills.first['units']).to eq(125)  # Most recent bill
      expect(bills.last['units']).to eq(175)   # First bill
    end

    it 'returns empty array for consumer with no bills' do
      bills = meter.get_bills('NONEXISTENT')
      expect(bills).to be_empty
    end
  end
end