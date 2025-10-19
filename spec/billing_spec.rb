require_relative '../lib/smart_eb/billing'

RSpec.describe SmartEB::Billing do
  describe '#calculate' do
    context 'with residential consumer' do
      it 'calculates correct total for 50 units' do
        billing = SmartEB::Billing.new(50, 'residential')
        result = billing.calculate
        
        expect(result[:energy_charge]).to eq(150.0)  # 50 × 3.0
        expect(result[:fixed_charge]).to eq(50)
        expect(result[:total]).to eq(200.0)
      end

      it 'calculates correct total for 150 units' do
        billing = SmartEB::Billing.new(150, 'residential')
        result = billing.calculate
        
        expect(result[:energy_charge]).to eq(525.0)  # (100 × 3.0) + (50 × 4.5)
        expect(result[:fixed_charge]).to eq(50)
        expect(result[:total]).to eq(575.0)
      end

      it 'calculates correct total for 275 units' do
        billing = SmartEB::Billing.new(275, 'residential')
        result = billing.calculate
        
        expect(result[:energy_charge]).to eq(1200.0)  # (100 × 3.0) + (100 × 4.5) + (75 × 6.0)
        expect(result[:fixed_charge]).to eq(50)
        expect(result[:total]).to eq(1250.0)
      end

      it 'calculates correct total for 420 units' do
        billing = SmartEB::Billing.new(420, 'residential')
        result = billing.calculate
        
        expect(result[:energy_charge]).to eq(2100.0)  # (100 × 3.0) + (100 × 4.5) + (100 × 6.0) + (120 × 7.5)
        expect(result[:fixed_charge]).to eq(50)
        expect(result[:total]).to eq(2150.0)
      end
    end

    context 'with commercial consumer' do
      it 'calculates correct total for 150 units' do
        billing = SmartEB::Billing.new(150, 'commercial')
        result = billing.calculate
        
        expect(result[:energy_charge]).to eq(525.0)  # (100 × 3.0) + (50 × 4.5)
        expect(result[:fixed_charge]).to eq(100)
        expect(result[:total]).to eq(625.0)
      end

      it 'calculates correct total for 275 units' do
        billing = SmartEB::Billing.new(275, 'commercial')
        result = billing.calculate
        
        expect(result[:energy_charge]).to eq(1200.0)  # (100 × 3.0) + (100 × 4.5) + (75 × 6.0)
        expect(result[:fixed_charge]).to eq(100)
        expect(result[:total]).to eq(1300.0)
      end
    end

    context 'with breakdown details' do
      it 'provides correct breakdown for 275 units' do
        billing = SmartEB::Billing.new(275, 'residential')
        result = billing.calculate
        
        expect(result[:breakdown]).to have(3).items
        expect(result[:breakdown][0][:range]).to eq('0-100')
        expect(result[:breakdown][0][:units]).to eq(100)
        expect(result[:breakdown][0][:charge]).to eq(300.0)
        
        expect(result[:breakdown][1][:range]).to eq('101-200')
        expect(result[:breakdown][1][:units]).to eq(100)
        expect(result[:breakdown][1][:charge]).to eq(450.0)
        
        expect(result[:breakdown][2][:range]).to eq('201-300')
        expect(result[:breakdown][2][:units]).to eq(75)
        expect(result[:breakdown][2][:charge]).to eq(450.0)
      end
    end

    context 'with invalid input' do
      it 'raises error for negative units' do
        expect { SmartEB::Billing.new(-10, 'residential') }.to raise_error(ArgumentError, 'Units must be a non-negative integer')
      end

      it 'raises error for non-integer units' do
        expect { SmartEB::Billing.new(10.5, 'residential') }.to raise_error(ArgumentError, 'Units must be a non-negative integer')
      end

      it 'raises error for invalid consumer type' do
        expect { SmartEB::Billing.new(100, 'invalid') }.to raise_error(ArgumentError, 'Invalid consumer type')
      end
    end
  end
end