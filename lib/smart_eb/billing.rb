module SmartEB
  class Billing
    SLABS = [
      { min: 0, max: 100, rate: 3.0 },
      { min: 101, max: 200, rate: 4.5 },
      { min: 201, max: 300, rate: 6.0 },
      { min: 301, max: Float::INFINITY, rate: 7.5 }
    ].freeze

    FIXED_CHARGES = {
      'residential' => 50,
      'commercial' => 100
    }.freeze

    def initialize(units_consumed, consumer_type = 'residential')
      raise ArgumentError, "Units must be a non-negative integer" unless units_consumed.is_a?(Integer) && units_consumed >= 0
      raise ArgumentError, "Invalid consumer type" unless FIXED_CHARGES.key?(consumer_type)
      
      @units_consumed = units_consumed
      @consumer_type = consumer_type
    end

    def calculate
      breakdown = []
      energy_charge = 0
      remaining_units = @units_consumed

      SLABS.each do |slab|
        break if remaining_units <= 0
        
        units_in_slab = [remaining_units, slab[:max] - slab[:min] + 1].min
        slab_charge = units_in_slab * slab[:rate]
        
        breakdown << {
          range: "#{slab[:min]}-#{slab[:max] == Float::INFINITY ? '∞' : slab[:max]}",
          units: units_in_slab,
          rate: slab[:rate],
          charge: slab_charge
        }
        
        energy_charge += slab_charge
        remaining_units -= units_in_slab
      end

      fixed_charge = FIXED_CHARGES[@consumer_type]
      total = energy_charge + fixed_charge

      {
        energy_charge: energy_charge,
        fixed_charge: fixed_charge,
        total: total,
        breakdown: breakdown
      }
    end
  end
end