require 'tk'
require_relative '../lib/smart_eb/db'
require_relative '../lib/smart_eb/meter'
require_relative '../lib/smart_eb/billing'

module SmartEB
  class GUI
    DEMO_USERNAME = 'admin'
    DEMO_PASSWORD = 'password123'

    def initialize
      @root = TkRoot.new
      @root.title = "Smart EB Management"
      @root.geometry = "400x300"
      
      # Initialize backend classes
      @db = SmartEB::DB.new
      @meter = SmartEB::Meter.new
      
      show_login_window
    end

    def show_login_window
      # Clear window
      @root.children.each(&:destroy)

      # Title
      TkLabel.new(@root) do
        text "Smart EB Management System"
        font TkFont.new('Arial 16 bold')
        pack(pady: 20)
      end

      # Login form frame
      login_frame = TkFrame.new(@root)
      login_frame.pack(pady: 20)

      # Username
      TkLabel.new(login_frame) do
        text "Username:"
        grid(row: 0, column: 0, sticky: 'e', padx: 5, pady: 5)
      end
      
      @username_entry = TkEntry.new(login_frame) do
        width 20
        grid(row: 0, column: 1, padx: 5, pady: 5)
      end

      # Password
      TkLabel.new(login_frame) do
        text "Password:"
        grid(row: 1, column: 0, sticky: 'e', padx: 5, pady: 5)
      end
      
      @password_entry = TkEntry.new(login_frame) do
        width 20
        show '*'
        grid(row: 1, column: 1, padx: 5, pady: 5)
      end

      # Login button
      TkButton.new(@root) do
        text "Login"
        command { handle_login }
        pack(pady: 20)
      end

      # Bind Enter key to login
      @root.bind('Return') { handle_login }
      @username_entry.focus
    end

    def handle_login
      username = @username_entry.get
      password = @password_entry.get

      if username == DEMO_USERNAME && password == DEMO_PASSWORD
        show_main_menu
      else
        Tk.messageBox(
          'type' => 'ok',
          'icon' => 'error',
          'title' => 'Login Failed',
          'message' => 'Invalid username or password!'
        )
        @username_entry.delete(0, 'end')
        @password_entry.delete(0, 'end')
        @username_entry.focus
      end
    end

    def show_main_menu
      # Clear window and resize
      @root.children.each(&:destroy)
      @root.geometry = "300x400"

      # Title
      TkLabel.new(@root) do
        text "Main Menu"
        font TkFont.new('Arial 16 bold')
        pack(pady: 20)
      end

      # Menu buttons
      button_frame = TkFrame.new(@root)
      button_frame.pack(pady: 20)

      # Add Consumer button - Opens form to add new consumer
      TkButton.new(button_frame) do
        text "Add Consumer"
        width 15
        command { show_add_consumer_form }
        pack(pady: 10)
      end

      # Meter Reading button - Opens form to record meter reading
      TkButton.new(button_frame) do
        text "Meter Reading"
        width 15
        command { show_meter_reading_form }
        pack(pady: 10)
      end

      # Generate Bill button - Opens form to generate bill
      TkButton.new(button_frame) do
        text "Generate Bill"
        width 15
        command { show_generate_bill_form }
        pack(pady: 10)
      end

      # Exit button
      TkButton.new(button_frame) do
        text "Exit"
        width 15
        command { @root.destroy }
        pack(pady: 10)
      end
    end

    # GUI FORM: Add Consumer popup window
    def show_add_consumer_form
      popup = TkToplevel.new(@root)
      popup.title = "Add Consumer"
      popup.geometry = "400x350"
      popup.resizable(false, false)

      # Form fields
      fields = {}
      
      TkLabel.new(popup, text: "Add New Consumer", font: TkFont.new('Arial 14 bold')).pack(pady: 10)
      
      form_frame = TkFrame.new(popup)
      form_frame.pack(pady: 10)
      
      # Name field
      TkLabel.new(form_frame, text: "Name:").grid(row: 0, column: 0, sticky: 'e', padx: 5, pady: 5)
      fields[:name] = TkEntry.new(form_frame, width: 25)
      fields[:name].grid(row: 0, column: 1, padx: 5, pady: 5)
      
      # Consumer ID field
      TkLabel.new(form_frame, text: "Consumer ID:").grid(row: 1, column: 0, sticky: 'e', padx: 5, pady: 5)
      fields[:consumer_id] = TkEntry.new(form_frame, width: 25)
      fields[:consumer_id].grid(row: 1, column: 1, padx: 5, pady: 5)
      
      # Address field
      TkLabel.new(form_frame, text: "Address:").grid(row: 2, column: 0, sticky: 'e', padx: 5, pady: 5)
      fields[:address] = TkEntry.new(form_frame, width: 25)
      fields[:address].grid(row: 2, column: 1, padx: 5, pady: 5)
      
      # Consumer Type field
      TkLabel.new(form_frame, text: "Consumer Type:").grid(row: 3, column: 0, sticky: 'e', padx: 5, pady: 5)
      fields[:consumer_type] = TkCombobox.new(form_frame, values: ['residential', 'commercial'], width: 22)
      fields[:consumer_type].set('residential')
      fields[:consumer_type].grid(row: 3, column: 1, padx: 5, pady: 5)
      
      # Meter Number field
      TkLabel.new(form_frame, text: "Meter No:").grid(row: 4, column: 0, sticky: 'e', padx: 5, pady: 5)
      fields[:meter_no] = TkEntry.new(form_frame, width: 25)
      fields[:meter_no].grid(row: 4, column: 1, padx: 5, pady: 5)
      
      # Buttons
      button_frame = TkFrame.new(popup)
      button_frame.pack(pady: 20)
      
      TkButton.new(button_frame) do
        text "Add Consumer"
        command { handle_add_consumer(fields, popup) }
        pack(side: 'left', padx: 10)
      end
      
      TkButton.new(button_frame) do
        text "Cancel"
        command { popup.destroy }
        pack(side: 'left', padx: 10)
      end
      
      fields[:name].focus
    end

    # BACKEND CALL: Handle add consumer form submission
    def handle_add_consumer(fields, popup)
      begin
        # Validate required fields
        name = fields[:name].get.strip
        consumer_id = fields[:consumer_id].get.strip
        address = fields[:address].get.strip
        consumer_type = fields[:consumer_type].get
        meter_no = fields[:meter_no].get.strip
        
        if name.empty? || consumer_id.empty? || address.empty? || meter_no.empty?
          raise ArgumentError, "All fields are required"
        end
        
        # Call backend to add consumer
        @db.add_consumer({
          name: name,
          consumer_id: consumer_id,
          address: address,
          consumer_type: consumer_type,
          meter_no: meter_no
        })
        
        popup.destroy
        Tk.messageBox(
          'type' => 'ok',
          'icon' => 'info',
          'title' => 'Success',
          'message' => "Consumer '#{name}' added successfully!"
        )
      rescue => e
        Tk.messageBox(
          'type' => 'ok',
          'icon' => 'error',
          'title' => 'Error',
          'message' => "Failed to add consumer: #{e.message}"
        )
      end
    end

    # GUI FORM: Meter Reading popup window
    def show_meter_reading_form
      popup = TkToplevel.new(@root)
      popup.title = "Meter Reading"
      popup.geometry = "350x250"
      popup.resizable(false, false)

      fields = {}
      
      TkLabel.new(popup, text: "Record Meter Reading", font: TkFont.new('Arial 14 bold')).pack(pady: 10)
      
      form_frame = TkFrame.new(popup)
      form_frame.pack(pady: 10)
      
      # Consumer ID field
      TkLabel.new(form_frame, text: "Consumer ID:").grid(row: 0, column: 0, sticky: 'e', padx: 5, pady: 10)
      fields[:consumer_id] = TkEntry.new(form_frame, width: 20)
      fields[:consumer_id].grid(row: 0, column: 1, padx: 5, pady: 10)
      
      # Previous Reading field
      TkLabel.new(form_frame, text: "Previous Reading:").grid(row: 1, column: 0, sticky: 'e', padx: 5, pady: 10)
      fields[:previous_reading] = TkEntry.new(form_frame, width: 20)
      fields[:previous_reading].grid(row: 1, column: 1, padx: 5, pady: 10)
      
      # Current Reading field
      TkLabel.new(form_frame, text: "Current Reading:").grid(row: 2, column: 0, sticky: 'e', padx: 5, pady: 10)
      fields[:current_reading] = TkEntry.new(form_frame, width: 20)
      fields[:current_reading].grid(row: 2, column: 1, padx: 5, pady: 10)
      
      # Buttons
      button_frame = TkFrame.new(popup)
      button_frame.pack(pady: 20)
      
      TkButton.new(button_frame) do
        text "Record Reading"
        command { handle_meter_reading(fields, popup) }
        pack(side: 'left', padx: 10)
      end
      
      TkButton.new(button_frame) do
        text "Cancel"
        command { popup.destroy }
        pack(side: 'left', padx: 10)
      end
      
      fields[:consumer_id].focus
    end

    # BACKEND CALL: Handle meter reading form submission
    def handle_meter_reading(fields, popup)
      begin
        consumer_id = fields[:consumer_id].get.strip
        previous_reading = fields[:previous_reading].get.strip
        current_reading = fields[:current_reading].get.strip
        
        if consumer_id.empty? || previous_reading.empty? || current_reading.empty?
          raise ArgumentError, "All fields are required"
        end
        
        previous_reading = Integer(previous_reading)
        current_reading = Integer(current_reading)
        
        # Call backend to add meter reading
        units = @meter.add_reading(consumer_id, previous_reading, current_reading)
        
        popup.destroy
        Tk.messageBox(
          'type' => 'ok',
          'icon' => 'info',
          'title' => 'Success',
          'message' => "Meter reading recorded successfully!\nUnits consumed: #{units}"
        )
      rescue ArgumentError => e
        Tk.messageBox(
          'type' => 'ok',
          'icon' => 'error',
          'title' => 'Error',
          'message' => "Invalid input: #{e.message}"
        )
      rescue => e
        Tk.messageBox(
          'type' => 'ok',
          'icon' => 'error',
          'title' => 'Error',
          'message' => "Failed to record reading: #{e.message}"
        )
      end
    end

    # GUI FORM: Generate Bill popup window
    def show_generate_bill_form
      popup = TkToplevel.new(@root)
      popup.title = "Generate Bill"
      popup.geometry = "300x150"
      popup.resizable(false, false)

      TkLabel.new(popup, text: "Generate Bill", font: TkFont.new('Arial 14 bold')).pack(pady: 10)
      
      form_frame = TkFrame.new(popup)
      form_frame.pack(pady: 10)
      
      # Consumer ID field
      TkLabel.new(form_frame, text: "Consumer ID:").grid(row: 0, column: 0, sticky: 'e', padx: 5, pady: 10)
      consumer_id_field = TkEntry.new(form_frame, width: 20)
      consumer_id_field.grid(row: 0, column: 1, padx: 5, pady: 10)
      
      # Buttons
      button_frame = TkFrame.new(popup)
      button_frame.pack(pady: 20)
      
      TkButton.new(button_frame) do
        text "Generate Bill"
        command { handle_generate_bill(consumer_id_field, popup) }
        pack(side: 'left', padx: 10)
      end
      
      TkButton.new(button_frame) do
        text "Cancel"
        command { popup.destroy }
        pack(side: 'left', padx: 10)
      end
      
      consumer_id_field.focus
    end

    # BACKEND CALL: Handle generate bill form submission
    def handle_generate_bill(consumer_id_field, popup)
      begin
        consumer_id = consumer_id_field.get.strip
        
        if consumer_id.empty?
          raise ArgumentError, "Consumer ID is required"
        end
        
        # Call backend to generate bill
        bill = @meter.generate_bill(consumer_id)
        
        popup.destroy
        
        # Display bill details in a new popup
        show_bill_details(bill)
        
      rescue => e
        Tk.messageBox(
          'type' => 'ok',
          'icon' => 'error',
          'title' => 'Error',
          'message' => "Failed to generate bill: #{e.message}"
        )
      end
    end

    # GUI DISPLAY: Show bill details in popup
    def show_bill_details(bill)
      popup = TkToplevel.new(@root)
      popup.title = "Electricity Bill"
      popup.geometry = "400x500"
      popup.resizable(false, false)
      
      # Bill content
      text_frame = TkFrame.new(popup)
      text_frame.pack(fill: 'both', expand: true, padx: 10, pady: 10)
      
      bill_text = TkText.new(text_frame) do
        width 50
        height 25
        wrap 'word'
        state 'disabled'
      end
      
      scrollbar = TkScrollbar.new(text_frame)
      bill_text.yscrollcommand(proc { |*args| scrollbar.set(*args) })
      scrollbar.command(proc { |*args| bill_text.yview(*args) })
      
      bill_text.pack(side: 'left', fill: 'both', expand: true)
      scrollbar.pack(side: 'right', fill: 'y')
      
      # Format bill content
      bill_content = "ELECTRICITY BILL\n"
      bill_content += "=" * 40 + "\n"
      bill_content += "Consumer ID: #{bill[:consumer_id]}\n"
      bill_content += "Consumer Name: #{bill[:consumer_name]}\n"
      bill_content += "Consumer Type: #{bill[:consumer_type]}\n"
      bill_content += "Meter No: #{bill[:meter_no]}\n"
      bill_content += "Bill Date: #{bill[:bill_date]}\n\n"
      bill_content += "METER READINGS:\n"
      bill_content += "Previous Reading: #{bill[:previous_reading]}\n"
      bill_content += "Current Reading: #{bill[:current_reading]}\n"
      bill_content += "Units Consumed: #{bill[:units]}\n\n"
      bill_content += "CHARGES BREAKDOWN:\n"
      bill[:breakdown].each do |slab|
        bill_content += "  #{slab[:range]} units: #{slab[:units]} × ₹#{slab[:rate]} = ₹#{slab[:charge]}\n"
      end
      bill_content += "\nEnergy Charge: ₹#{bill[:energy_charge]}\n"
      bill_content += "Fixed Charge: ₹#{bill[:fixed_charge]}\n"
      bill_content += "TOTAL AMOUNT: ₹#{bill[:total]}\n"
      bill_content += "=" * 40
      
      bill_text.state('normal')
      bill_text.insert('end', bill_content)
      bill_text.state('disabled')
      
      # Close button
      TkButton.new(popup) do
        text "Close"
        command { popup.destroy }
        pack(pady: 10)
      end
    end

    def start
      Tk.mainloop
    end
  end
end

# Start the GUI application
if __FILE__ == $0
  begin
    app = SmartEB::GUI.new
    app.start
  rescue => e
    puts "Error starting application: #{e.message}"
    puts "Make sure all required gems are installed: bundle install"
  end
end