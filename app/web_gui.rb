require 'webrick'
require 'json'
require_relative '../lib/smart_eb/db'
require_relative '../lib/smart_eb/meter'
require_relative '../lib/smart_eb/billing'

class SmartEBWebServer
  def initialize
    @db = SmartEB::DB.new
    @meter = SmartEB::Meter.new
    @server = WEBrick::HTTPServer.new(Port: 3000)
    setup_routes
  end

  def setup_routes
    @server.mount_proc '/' do |req, res|
      res.content_type = 'text/html'
      res.body = main_page
    end

    @server.mount_proc '/add_consumer' do |req, res|
      if req.request_method == 'POST'
        handle_add_consumer(req, res)
      else
        res.content_type = 'text/html'
        res.body = add_consumer_form
      end
    end

    @server.mount_proc '/meter_reading' do |req, res|
      if req.request_method == 'POST'
        handle_meter_reading(req, res)
      else
        res.content_type = 'text/html'
        res.body = meter_reading_form
      end
    end

    @server.mount_proc '/generate_bill' do |req, res|
      if req.request_method == 'POST'
        handle_generate_bill(req, res)
      else
        res.content_type = 'text/html'
        res.body = generate_bill_form
      end
    end
    
    @server.mount_proc '/prepaid_recharge' do |req, res|
      if req.request_method == 'POST'
        handle_prepaid_recharge(req, res)
      else
        res.content_type = 'text/html'
        res.body = prepaid_recharge_form
      end
    end
    
    @server.mount_proc '/payment_gateway' do |req, res|
      if req.request_method == 'POST'
        handle_payment_confirmation(req, res)
      else
        res.content_type = 'text/html'
        res.body = payment_gateway_page(req.query)
      end
    end
  end

  def main_page
    <<~HTML
      <!DOCTYPE html>
      <html>
      <head>
        <title>Smart EB Management System</title>
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <style>
          * { margin: 0; padding: 0; box-sizing: border-box; }
          
          body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
            overflow-x: hidden;
          }
          
          .intro-section {
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            text-align: center;
            color: white;
            position: relative;
          }
          
          .intro-content {
            max-width: 800px;
            padding: 40px;
            animation: fadeInUp 1s ease-out;
          }
          
          .logo {
            font-size: 4rem;
            font-weight: bold;
            margin-bottom: 20px;
            text-shadow: 2px 2px 4px rgba(0,0,0,0.3);
            background: linear-gradient(45deg, #FFD700, #FFA500);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            background-clip: text;
          }
          
          .tagline {
            font-size: 1.5rem;
            margin-bottom: 30px;
            opacity: 0.9;
          }
          
          .description {
            font-size: 1.1rem;
            line-height: 1.6;
            margin-bottom: 40px;
            opacity: 0.8;
          }
          
          .features {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
            gap: 20px;
            margin: 40px 0;
          }
          
          .feature-card {
            background: rgba(255,255,255,0.1);
            padding: 20px;
            border-radius: 15px;
            backdrop-filter: blur(10px);
            border: 1px solid rgba(255,255,255,0.2);
            transition: transform 0.3s ease;
          }
          
          .feature-card:hover {
            transform: translateY(-5px);
          }
          
          .feature-icon {
            font-size: 2.5rem;
            margin-bottom: 10px;
          }
          
          .enter-btn {
            background: linear-gradient(45deg, #FF6B6B, #4ECDC4);
            color: white;
            padding: 15px 40px;
            border: none;
            border-radius: 50px;
            font-size: 1.2rem;
            font-weight: bold;
            cursor: pointer;
            transition: all 0.3s ease;
            box-shadow: 0 8px 25px rgba(0,0,0,0.2);
            text-decoration: none;
            display: inline-block;
            margin-top: 20px;
          }
          
          .enter-btn:hover {
            transform: translateY(-3px);
            box-shadow: 0 12px 35px rgba(0,0,0,0.3);
          }
          
          .dashboard-section {
            min-height: 100vh;
            background: #f8f9fa;
            padding: 40px 20px;
            display: none;
          }
          
          .dashboard-container {
            max-width: 1200px;
            margin: 0 auto;
          }
          
          .dashboard-header {
            text-align: center;
            margin-bottom: 50px;
          }
          
          .dashboard-title {
            font-size: 2.5rem;
            color: #2c3e50;
            margin-bottom: 10px;
          }
          
          .dashboard-subtitle {
            color: #7f8c8d;
            font-size: 1.1rem;
          }
          
          .menu-grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
            gap: 30px;
            margin-top: 40px;
          }
          
          .menu-card {
            background: white;
            border-radius: 20px;
            padding: 40px 30px;
            text-align: center;
            box-shadow: 0 10px 30px rgba(0,0,0,0.1);
            transition: all 0.3s ease;
            border: 2px solid transparent;
            position: relative;
            overflow: hidden;
          }
          
          .menu-card::before {
            content: '';
            position: absolute;
            top: 0;
            left: -100%;
            width: 100%;
            height: 100%;
            background: linear-gradient(90deg, transparent, rgba(255,255,255,0.4), transparent);
            transition: left 0.5s;
          }
          
          .menu-card:hover::before {
            left: 100%;
          }
          
          .menu-card:hover {
            transform: translateY(-10px);
            box-shadow: 0 20px 40px rgba(0,0,0,0.15);
          }
          
          .menu-card.add-consumer {
            border-color: #27ae60;
          }
          
          .menu-card.meter-reading {
            border-color: #e67e22;
          }
          
          .menu-card.generate-bill {
            border-color: #8e44ad;
          }
          
          .menu-card.prepaid-recharge {
            border-color: #f39c12;
          }
          
          .menu-icon {
            font-size: 4rem;
            margin-bottom: 20px;
          }
          
          .add-consumer .menu-icon { color: #27ae60; }
          .meter-reading .menu-icon { color: #e67e22; }
          .generate-bill .menu-icon { color: #8e44ad; }
          .prepaid-recharge .menu-icon { color: #f39c12; }
          
          .menu-title {
            font-size: 1.5rem;
            font-weight: bold;
            margin-bottom: 15px;
            color: #2c3e50;
          }
          
          .menu-description {
            color: #7f8c8d;
            margin-bottom: 25px;
            line-height: 1.5;
          }
          
          .menu-btn {
            background: linear-gradient(45deg, #667eea, #764ba2);
            color: white;
            padding: 12px 30px;
            border: none;
            border-radius: 25px;
            font-weight: bold;
            cursor: pointer;
            transition: all 0.3s ease;
            text-decoration: none;
            display: inline-block;
          }
          
          .menu-btn:hover {
            transform: scale(1.05);
            box-shadow: 0 5px 15px rgba(0,0,0,0.2);
          }
          
          .back-to-intro {
            position: fixed;
            top: 20px;
            left: 20px;
            background: rgba(255,255,255,0.2);
            color: white;
            border: none;
            padding: 10px 20px;
            border-radius: 20px;
            cursor: pointer;
            backdrop-filter: blur(10px);
            transition: all 0.3s ease;
          }
          
          .back-to-intro:hover {
            background: rgba(255,255,255,0.3);
          }
          
          @keyframes fadeInUp {
            from {
              opacity: 0;
              transform: translateY(30px);
            }
            to {
              opacity: 1;
              transform: translateY(0);
            }
          }
          
          .floating-elements {
            position: absolute;
            width: 100%;
            height: 100%;
            overflow: hidden;
            z-index: -1;
          }
          
          .floating-elements::before,
          .floating-elements::after {
            content: '';
            position: absolute;
            border-radius: 50%;
            background: rgba(255,255,255,0.1);
            animation: float 6s ease-in-out infinite;
          }
          
          .floating-elements::before {
            width: 200px;
            height: 200px;
            top: 20%;
            left: 10%;
            animation-delay: 0s;
          }
          
          .floating-elements::after {
            width: 150px;
            height: 150px;
            bottom: 20%;
            right: 10%;
            animation-delay: 3s;
          }
          
          @keyframes float {
            0%, 100% { transform: translateY(0px); }
            50% { transform: translateY(-20px); }
          }
        </style>
      </head>
      <body>
        <!-- Intro Section -->
        <div class="intro-section" id="intro">
          <div class="floating-elements"></div>
          <div class="intro-content">
            <div class="logo">⚡ Smart EB</div>
            <div class="tagline">Intelligent Electricity Board Management</div>
            <div class="description">
              Welcome to the future of electricity management! Our Smart EB Management System 
              revolutionizes how electricity boards handle consumer data, meter readings, and billing 
              with cutting-edge technology and user-friendly interfaces.
            </div>
            
            <div class="features">
              <div class="feature-card">
                <div class="feature-icon">👥</div>
                <h3>Consumer Management</h3>
                <p>Effortlessly manage residential and commercial consumers</p>
              </div>
              <div class="feature-card">
                <div class="feature-icon">📊</div>
                <h3>Smart Billing</h3>
                <p>Automated slab-based billing with detailed breakdowns</p>
              </div>
              <div class="feature-card">
                <div class="feature-icon">⚡</div>
                <h3>Real-time Tracking</h3>
                <p>Monitor electricity consumption and generate instant reports</p>
              </div>
            </div>
            
            <button class="enter-btn" onclick="showDashboard()">Enter Dashboard</button>
          </div>
        </div>
        
        <!-- Dashboard Section -->
        <div class="dashboard-section" id="dashboard">
          <button class="back-to-intro" onclick="showIntro()">← Back to Intro</button>
          
          <div class="dashboard-container">
            <div class="dashboard-header">
              <h1 class="dashboard-title">Smart EB Dashboard</h1>
              <p class="dashboard-subtitle">Manage your electricity board operations efficiently</p>
            </div>
            
            <div class="menu-grid">
              <div class="menu-card add-consumer">
                <div class="menu-icon">👤</div>
                <h3 class="menu-title">Add Consumer</h3>
                <p class="menu-description">
                  Register new electricity consumers with complete details including 
                  personal information, address, and meter specifications.
                </p>
                <a href="/add_consumer" class="menu-btn">Add New Consumer</a>
              </div>
              
              <div class="menu-card meter-reading">
                <div class="menu-icon">📋</div>
                <h3 class="menu-title">Meter Reading</h3>
                <p class="menu-description">
                  Record monthly meter readings to track electricity consumption 
                  and calculate accurate billing amounts.
                </p>
                <a href="/meter_reading" class="menu-btn">Record Reading</a>
              </div>
              
              <div class="menu-card generate-bill">
                <div class="menu-icon">🧾</div>
                <h3 class="menu-title">Generate Bill</h3>
                <p class="menu-description">
                  Create detailed electricity bills with slab-based pricing, 
                  consumption breakdown, and payment information.
                </p>
                <a href="/generate_bill" class="menu-btn">Generate Bill</a>
              </div>
              
              <div class="menu-card prepaid-recharge">
                <div class="menu-icon">💳</div>
                <h3 class="menu-title">Prepaid Recharge</h3>
                <p class="menu-description">
                  Add balance to prepaid consumer accounts for 
                  advance electricity usage payments.
                </p>
                <a href="/prepaid_recharge" class="menu-btn">Recharge Account</a>
              </div>
            </div>
          </div>
        </div>
        
        <script>
          function showDashboard() {
            document.getElementById('intro').style.display = 'none';
            document.getElementById('dashboard').style.display = 'block';
          }
          
          function showIntro() {
            document.getElementById('intro').style.display = 'flex';
            document.getElementById('dashboard').style.display = 'none';
          }
        </script>
      </body>
      </html>
    HTML
  end

  def add_consumer_form
    <<~HTML
      <!DOCTYPE html>
      <html>
      <head>
        <title>Add Consumer - Smart EB</title>
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <style>
          * { margin: 0; padding: 0; box-sizing: border-box; }
          
          body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: linear-gradient(135deg, #27ae60 0%, #2ecc71 100%);
            min-height: 100vh;
            padding: 20px;
          }
          
          .container {
            max-width: 600px;
            margin: 0 auto;
            background: white;
            border-radius: 20px;
            box-shadow: 0 20px 40px rgba(0,0,0,0.1);
            overflow: hidden;
            animation: slideIn 0.5s ease-out;
          }
          
          .header {
            background: linear-gradient(45deg, #27ae60, #2ecc71);
            color: white;
            padding: 30px;
            text-align: center;
          }
          
          .header h2 {
            font-size: 2rem;
            margin-bottom: 10px;
          }
          
          .header p {
            opacity: 0.9;
            font-size: 1.1rem;
          }
          
          .form-container {
            padding: 40px;
          }
          
          .form-group {
            margin-bottom: 25px;
          }
          
          label {
            display: block;
            margin-bottom: 8px;
            font-weight: 600;
            color: #2c3e50;
            font-size: 1rem;
          }
          
          input, select {
            width: 100%;
            padding: 15px;
            border: 2px solid #ecf0f1;
            border-radius: 10px;
            font-size: 1rem;
            transition: all 0.3s ease;
            background: #f8f9fa;
          }
          
          input:focus, select:focus {
            outline: none;
            border-color: #27ae60;
            background: white;
            box-shadow: 0 0 0 3px rgba(39, 174, 96, 0.1);
          }
          
          .button-group {
            display: flex;
            gap: 15px;
            margin-top: 30px;
          }
          
          button {
            flex: 1;
            padding: 15px;
            border: none;
            border-radius: 10px;
            font-size: 1rem;
            font-weight: 600;
            cursor: pointer;
            transition: all 0.3s ease;
          }
          
          .submit-btn {
            background: linear-gradient(45deg, #27ae60, #2ecc71);
            color: white;
          }
          
          .submit-btn:hover {
            transform: translateY(-2px);
            box-shadow: 0 8px 25px rgba(39, 174, 96, 0.3);
          }
          
          .back-btn {
            background: #95a5a6;
            color: white;
          }
          
          .back-btn:hover {
            background: #7f8c8d;
            transform: translateY(-2px);
          }
          
          @keyframes slideIn {
            from {
              opacity: 0;
              transform: translateY(30px);
            }
            to {
              opacity: 1;
              transform: translateY(0);
            }
          }
          
          .icon {
            font-size: 3rem;
            margin-bottom: 15px;
          }
        </style>
      </head>
      <body>
        <div class="container">
          <div class="header">
            <div class="icon">👤</div>
            <h2>Add New Consumer</h2>
            <p>Register a new electricity consumer in the system</p>
          </div>
          
          <div class="form-container">
            <form method="POST">
              <div class="form-group">
                <label for="name">Full Name</label>
                <input type="text" id="name" name="name" placeholder="Enter consumer's full name" required>
              </div>
              
              <div class="form-group">
                <label for="consumer_id">Consumer ID</label>
                <input type="text" id="consumer_id" name="consumer_id" placeholder="Enter unique consumer ID" required>
              </div>
              
              <div class="form-group">
                <label for="address">Address</label>
                <input type="text" id="address" name="address" placeholder="Enter complete address" required>
              </div>
              
              <div class="form-group">
                <label for="consumer_type">Consumer Type</label>
                <select id="consumer_type" name="consumer_type">
                  <option value="residential">Residential</option>
                  <option value="commercial">Commercial</option>
                </select>
              </div>
              
              <div class="form-group">
                <label for="billing_type">Billing Type</label>
                <select id="billing_type" name="billing_type">
                  <option value="postpaid">Postpaid</option>
                  <option value="prepaid">Prepaid</option>
                </select>
              </div>
              
              <div class="form-group">
                <label for="meter_no">Meter Number</label>
                <input type="text" id="meter_no" name="meter_no" placeholder="Enter meter number" required>
              </div>
              
              <div class="button-group">
                <button type="button" class="back-btn" onclick="location.href='/'">Back to Dashboard</button>
                <button type="submit" class="submit-btn">Add Consumer</button>
              </div>
            </form>
          </div>
        </div>
      </body>
      </html>
    HTML
  end

  def meter_reading_form
    <<~HTML
      <!DOCTYPE html>
      <html>
      <head>
        <title>Meter Reading - Smart EB</title>
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <style>
          * { margin: 0; padding: 0; box-sizing: border-box; }
          
          body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: linear-gradient(135deg, #e67e22 0%, #f39c12 100%);
            min-height: 100vh;
            padding: 20px;
          }
          
          .container {
            max-width: 600px;
            margin: 0 auto;
            background: white;
            border-radius: 20px;
            box-shadow: 0 20px 40px rgba(0,0,0,0.1);
            overflow: hidden;
            animation: slideIn 0.5s ease-out;
          }
          
          .header {
            background: linear-gradient(45deg, #e67e22, #f39c12);
            color: white;
            padding: 30px;
            text-align: center;
          }
          
          .header h2 {
            font-size: 2rem;
            margin-bottom: 10px;
          }
          
          .header p {
            opacity: 0.9;
            font-size: 1.1rem;
          }
          
          .form-container {
            padding: 40px;
          }
          
          .form-group {
            margin-bottom: 25px;
          }
          
          label {
            display: block;
            margin-bottom: 8px;
            font-weight: 600;
            color: #2c3e50;
            font-size: 1rem;
          }
          
          input {
            width: 100%;
            padding: 15px;
            border: 2px solid #ecf0f1;
            border-radius: 10px;
            font-size: 1rem;
            transition: all 0.3s ease;
            background: #f8f9fa;
          }
          
          input:focus {
            outline: none;
            border-color: #e67e22;
            background: white;
            box-shadow: 0 0 0 3px rgba(230, 126, 34, 0.1);
          }
          
          .button-group {
            display: flex;
            gap: 15px;
            margin-top: 30px;
          }
          
          button {
            flex: 1;
            padding: 15px;
            border: none;
            border-radius: 10px;
            font-size: 1rem;
            font-weight: 600;
            cursor: pointer;
            transition: all 0.3s ease;
          }
          
          .submit-btn {
            background: linear-gradient(45deg, #e67e22, #f39c12);
            color: white;
          }
          
          .submit-btn:hover {
            transform: translateY(-2px);
            box-shadow: 0 8px 25px rgba(230, 126, 34, 0.3);
          }
          
          .back-btn {
            background: #95a5a6;
            color: white;
          }
          
          .back-btn:hover {
            background: #7f8c8d;
            transform: translateY(-2px);
          }
          
          @keyframes slideIn {
            from {
              opacity: 0;
              transform: translateY(30px);
            }
            to {
              opacity: 1;
              transform: translateY(0);
            }
          }
          
          .icon {
            font-size: 3rem;
            margin-bottom: 15px;
          }
          
          .info-box {
            background: #fff3cd;
            border: 1px solid #ffeaa7;
            border-radius: 10px;
            padding: 15px;
            margin-bottom: 25px;
            color: #856404;
          }
        </style>
      </head>
      <body>
        <div class="container">
          <div class="header">
            <div class="icon">📋</div>
            <h2>Record Meter Reading</h2>
            <p>Track electricity consumption for accurate billing</p>
          </div>
          
          <div class="form-container">
            <div class="info-box">
              <strong>Note:</strong> Ensure current reading is greater than previous reading for accurate calculation.
            </div>
            
            <form method="POST">
              <div class="form-group">
                <label for="consumer_id">Consumer ID</label>
                <input type="text" id="consumer_id" name="consumer_id" placeholder="Enter consumer ID" required>
              </div>
              
              <div class="form-group">
                <label for="previous_reading">Previous Reading (kWh)</label>
                <input type="number" id="previous_reading" name="previous_reading" placeholder="Enter previous meter reading" required>
              </div>
              
              <div class="form-group">
                <label for="current_reading">Current Reading (kWh)</label>
                <input type="number" id="current_reading" name="current_reading" placeholder="Enter current meter reading" required>
              </div>
              
              <div class="button-group">
                <button type="button" class="back-btn" onclick="location.href='/'">Back to Dashboard</button>
                <button type="submit" class="submit-btn">Record Reading</button>
              </div>
            </form>
          </div>
        </div>
      </body>
      </html>
    HTML
  end

  def payment_gateway_page(params)
    consumer_id = params['consumer_id']
    amount = params['recharge_amount']
    
    <<~HTML
      <!DOCTYPE html>
      <html>
      <head>
        <title>Payment Gateway - Smart EB</title>
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <style>
          * { margin: 0; padding: 0; box-sizing: border-box; }
          
          body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
            padding: 20px;
          }
          
          .container {
            max-width: 600px;
            margin: 0 auto;
            background: white;
            border-radius: 20px;
            box-shadow: 0 20px 40px rgba(0,0,0,0.1);
            overflow: hidden;
            animation: slideIn 0.5s ease-out;
          }
          
          .header {
            background: linear-gradient(45deg, #667eea, #764ba2);
            color: white;
            padding: 30px;
            text-align: center;
          }
          
          .header h2 {
            font-size: 2rem;
            margin-bottom: 10px;
          }
          
          .payment-content {
            padding: 40px;
            text-align: center;
          }
          
          .payment-details {
            background: #f8f9fa;
            border-radius: 15px;
            padding: 25px;
            margin-bottom: 30px;
          }
          
          .amount-display {
            font-size: 2.5rem;
            font-weight: bold;
            color: #27ae60;
            margin: 15px 0;
          }
          
          .qr-section {
            background: white;
            border-radius: 15px;
            padding: 30px;
            margin: 30px 0;
            box-shadow: 0 5px 15px rgba(0,0,0,0.1);
          }
          
          .qr-code {
            width: 200px;
            height: 200px;
            margin: 20px auto;
            background: #f0f0f0;
            border: 2px solid #ddd;
            border-radius: 10px;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 3rem;
            position: relative;
          }
          
          .qr-pattern {
            width: 180px;
            height: 180px;
            background-image: 
              repeating-linear-gradient(0deg, #000, #000 3px, transparent 3px, transparent 6px),
              repeating-linear-gradient(90deg, #000, #000 3px, transparent 3px, transparent 6px);
            opacity: 0.8;
          }
          
          .payment-methods {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(120px, 1fr));
            gap: 15px;
            margin: 30px 0;
          }
          
          .payment-method {
            background: #f8f9fa;
            border-radius: 10px;
            padding: 15px;
            text-align: center;
            border: 2px solid #e9ecef;
          }
          
          .payment-method.active {
            border-color: #667eea;
            background: #e3f2fd;
          }
          
          .method-icon {
            font-size: 2rem;
            margin-bottom: 8px;
          }
          
          .timer {
            background: #fff3cd;
            border: 1px solid #ffeaa7;
            border-radius: 10px;
            padding: 15px;
            margin: 20px 0;
            color: #856404;
          }
          
          .timer-display {
            font-size: 1.5rem;
            font-weight: bold;
            color: #e67e22;
          }
          
          .button-group {
            display: flex;
            gap: 15px;
            margin-top: 30px;
          }
          
          button {
            flex: 1;
            padding: 15px;
            border: none;
            border-radius: 10px;
            font-size: 1rem;
            font-weight: 600;
            cursor: pointer;
            transition: all 0.3s ease;
          }
          
          .confirm-btn {
            background: linear-gradient(45deg, #27ae60, #2ecc71);
            color: white;
          }
          
          .confirm-btn:hover {
            transform: translateY(-2px);
            box-shadow: 0 8px 25px rgba(39, 174, 96, 0.3);
          }
          
          .back-btn {
            background: #95a5a6;
            color: white;
          }
          
          .back-btn:hover {
            background: #7f8c8d;
            transform: translateY(-2px);
          }
          
          @keyframes slideIn {
            from {
              opacity: 0;
              transform: translateY(30px);
            }
            to {
              opacity: 1;
              transform: translateY(0);
            }
          }
          
          .security-info {
            background: #e8f5e8;
            border: 1px solid #c3e6c3;
            border-radius: 10px;
            padding: 15px;
            margin-top: 20px;
            font-size: 0.9rem;
            color: #2d5a2d;
          }
        </style>
      </head>
      <body>
        <div class="container">
          <div class="header">
            <h2>💳 Secure Payment Gateway</h2>
            <p>Complete your prepaid recharge payment</p>
          </div>
          
          <div class="payment-content">
            <div class="payment-details">
              <h3>Payment Summary</h3>
              <p><strong>Consumer ID:</strong> #{consumer_id}</p>
              <div class="amount-display">₹#{amount}</div>
              <p>Prepaid Electricity Recharge</p>
            </div>
            
            <div class="payment-methods">
              <div class="payment-method active">
                <div class="method-icon">📱</div>
                <div>UPI</div>
              </div>
              <div class="payment-method">
                <div class="method-icon">💳</div>
                <div>Card</div>
              </div>
              <div class="payment-method">
                <div class="method-icon">🏦</div>
                <div>Net Banking</div>
              </div>
              <div class="payment-method">
                <div class="method-icon">💰</div>
                <div>Wallet</div>
              </div>
            </div>
            
            <div class="qr-section">
              <h4>Scan QR Code to Pay</h4>
              <div class="qr-code">
                <div class="qr-pattern"></div>
              </div>
              <p><strong>UPI ID:</strong> smarteb@paytm</p>
              <p>Scan with any UPI app (PhonePe, GPay, Paytm)</p>
            </div>
            
            <div class="timer">
              <p>⏰ <strong>Session expires in:</strong></p>
              <div class="timer-display" id="countdown">09:59</div>
            </div>
            
            <form method="POST">
              <input type="hidden" name="consumer_id" value="#{consumer_id}">
              <input type="hidden" name="recharge_amount" value="#{amount}">
              
              <div class="button-group">
                <button type="button" class="back-btn" onclick="location.href='/prepaid_recharge'">Back</button>
                <button type="submit" class="confirm-btn">Payment Completed</button>
              </div>
            </form>
            
            <div class="security-info">
              🔒 <strong>Secure Payment:</strong> Your payment is protected by 256-bit SSL encryption. 
              This is a demo payment gateway for Smart EB Management System.
            </div>
          </div>
        </div>
        
        <script>
          // Countdown timer
          let timeLeft = 600; // 10 minutes
          const countdown = document.getElementById('countdown');
          
          function updateTimer() {
            const minutes = Math.floor(timeLeft / 60);
            const seconds = timeLeft % 60;
            countdown.textContent = `${minutes.toString().padStart(2, '0')}:${seconds.toString().padStart(2, '0')}`;
            
            if (timeLeft <= 0) {
              alert('Payment session expired. Please try again.');
              location.href = '/prepaid_recharge';
            }
            
            timeLeft--;
          }
          
          setInterval(updateTimer, 1000);
          updateTimer();
        </script>
      </body>
      </html>
    HTML
  end

  def prepaid_recharge_form
    <<~HTML
      <!DOCTYPE html>
      <html>
      <head>
        <title>Prepaid Recharge - Smart EB</title>
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <style>
          * { margin: 0; padding: 0; box-sizing: border-box; }
          
          body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: linear-gradient(135deg, #f39c12 0%, #e67e22 100%);
            min-height: 100vh;
            padding: 20px;
          }
          
          .container {
            max-width: 600px;
            margin: 0 auto;
            background: white;
            border-radius: 20px;
            box-shadow: 0 20px 40px rgba(0,0,0,0.1);
            overflow: hidden;
            animation: slideIn 0.5s ease-out;
          }
          
          .header {
            background: linear-gradient(45deg, #f39c12, #e67e22);
            color: white;
            padding: 30px;
            text-align: center;
          }
          
          .header h2 {
            font-size: 2rem;
            margin-bottom: 10px;
          }
          
          .header p {
            opacity: 0.9;
            font-size: 1.1rem;
          }
          
          .form-container {
            padding: 40px;
          }
          
          .form-group {
            margin-bottom: 25px;
          }
          
          label {
            display: block;
            margin-bottom: 8px;
            font-weight: 600;
            color: #2c3e50;
            font-size: 1rem;
          }
          
          input {
            width: 100%;
            padding: 15px;
            border: 2px solid #ecf0f1;
            border-radius: 10px;
            font-size: 1rem;
            transition: all 0.3s ease;
            background: #f8f9fa;
          }
          
          input:focus {
            outline: none;
            border-color: #f39c12;
            background: white;
            box-shadow: 0 0 0 3px rgba(243, 156, 18, 0.1);
          }
          
          .button-group {
            display: flex;
            gap: 15px;
            margin-top: 30px;
          }
          
          button {
            flex: 1;
            padding: 15px;
            border: none;
            border-radius: 10px;
            font-size: 1rem;
            font-weight: 600;
            cursor: pointer;
            transition: all 0.3s ease;
          }
          
          .submit-btn {
            background: linear-gradient(45deg, #f39c12, #e67e22);
            color: white;
          }
          
          .submit-btn:hover {
            transform: translateY(-2px);
            box-shadow: 0 8px 25px rgba(243, 156, 18, 0.3);
          }
          
          .back-btn {
            background: #95a5a6;
            color: white;
          }
          
          .back-btn:hover {
            background: #7f8c8d;
            transform: translateY(-2px);
          }
          
          @keyframes slideIn {
            from {
              opacity: 0;
              transform: translateY(30px);
            }
            to {
              opacity: 1;
              transform: translateY(0);
            }
          }
          
          .icon {
            font-size: 3rem;
            margin-bottom: 15px;
          }
          
          .info-box {
            background: #fff3cd;
            border: 1px solid #ffeaa7;
            border-radius: 10px;
            padding: 15px;
            margin-bottom: 25px;
            color: #856404;
          }
        </style>
      </head>
      <body>
        <div class="container">
          <div class="header">
            <div class="icon">💳</div>
            <h2>Prepaid Recharge</h2>
            <p>Add balance to prepaid consumer account</p>
          </div>
          
          <div class="form-container">
            <div class="info-box">
              <strong>Note:</strong> Recharge amount will be added to the consumer's prepaid balance for future electricity usage.
            </div>
            
            <form action="/payment_gateway" method="GET">
              <div class="form-group">
                <label for="consumer_id">Consumer ID</label>
                <input type="text" id="consumer_id" name="consumer_id" placeholder="Enter prepaid consumer ID" required>
              </div>
              
              <div class="form-group">
                <label for="recharge_amount">Recharge Amount (₹)</label>
                <input type="number" id="recharge_amount" name="recharge_amount" placeholder="Enter recharge amount" min="1" step="0.01" required>
              </div>
              
              <div class="button-group">
                <button type="button" class="back-btn" onclick="location.href='/'">Back to Dashboard</button>
                <button type="submit" class="submit-btn">Proceed to Payment</button>
              </div>
            </form>
          </div>
        </div>
      </body>
      </html>
    HTML
  end

  def generate_bill_form
    <<~HTML
      <!DOCTYPE html>
      <html>
      <head>
        <title>Generate Bill - Smart EB</title>
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <style>
          * { margin: 0; padding: 0; box-sizing: border-box; }
          
          body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: linear-gradient(135deg, #8e44ad 0%, #9b59b6 100%);
            min-height: 100vh;
            padding: 20px;
          }
          
          .container {
            max-width: 600px;
            margin: 0 auto;
            background: white;
            border-radius: 20px;
            box-shadow: 0 20px 40px rgba(0,0,0,0.1);
            overflow: hidden;
            animation: slideIn 0.5s ease-out;
          }
          
          .header {
            background: linear-gradient(45deg, #8e44ad, #9b59b6);
            color: white;
            padding: 30px;
            text-align: center;
          }
          
          .header h2 {
            font-size: 2rem;
            margin-bottom: 10px;
          }
          
          .header p {
            opacity: 0.9;
            font-size: 1.1rem;
          }
          
          .form-container {
            padding: 40px;
          }
          
          .form-group {
            margin-bottom: 25px;
          }
          
          label {
            display: block;
            margin-bottom: 8px;
            font-weight: 600;
            color: #2c3e50;
            font-size: 1rem;
          }
          
          input {
            width: 100%;
            padding: 15px;
            border: 2px solid #ecf0f1;
            border-radius: 10px;
            font-size: 1rem;
            transition: all 0.3s ease;
            background: #f8f9fa;
          }
          
          input:focus {
            outline: none;
            border-color: #8e44ad;
            background: white;
            box-shadow: 0 0 0 3px rgba(142, 68, 173, 0.1);
          }
          
          .button-group {
            display: flex;
            gap: 15px;
            margin-top: 30px;
          }
          
          button {
            flex: 1;
            padding: 15px;
            border: none;
            border-radius: 10px;
            font-size: 1rem;
            font-weight: 600;
            cursor: pointer;
            transition: all 0.3s ease;
          }
          
          .submit-btn {
            background: linear-gradient(45deg, #8e44ad, #9b59b6);
            color: white;
          }
          
          .submit-btn:hover {
            transform: translateY(-2px);
            box-shadow: 0 8px 25px rgba(142, 68, 173, 0.3);
          }
          
          .back-btn {
            background: #95a5a6;
            color: white;
          }
          
          .back-btn:hover {
            background: #7f8c8d;
            transform: translateY(-2px);
          }
          
          @keyframes slideIn {
            from {
              opacity: 0;
              transform: translateY(30px);
            }
            to {
              opacity: 1;
              transform: translateY(0);
            }
          }
          
          .icon {
            font-size: 3rem;
            margin-bottom: 15px;
          }
          
          .pricing-info {
            background: #e8f5e8;
            border: 1px solid #c3e6c3;
            border-radius: 10px;
            padding: 20px;
            margin-bottom: 25px;
          }
          
          .pricing-info h4 {
            color: #27ae60;
            margin-bottom: 15px;
          }
          
          .pricing-table {
            font-size: 0.9rem;
            color: #2c3e50;
          }
          
          .pricing-table div {
            margin-bottom: 5px;
          }
        </style>
      </head>
      <body>
        <div class="container">
          <div class="header">
            <div class="icon">🧾</div>
            <h2>Generate Bill</h2>
            <p>Create detailed electricity bill with consumption breakdown</p>
          </div>
          
          <div class="form-container">
            <div class="pricing-info">
              <h4>Current Pricing Structure</h4>
              <div class="pricing-table">
                <div>• 0-100 units: ₹3.0 per unit</div>
                <div>• 101-200 units: ₹4.5 per unit</div>
                <div>• 201-300 units: ₹6.0 per unit</div>
                <div>• Above 300 units: ₹7.5 per unit</div>
                <div style="margin-top: 10px;">
                  <strong>Fixed Charges:</strong> Residential ₹50 | Commercial ₹100
                </div>
              </div>
            </div>
            
            <form method="POST">
              <div class="form-group">
                <label for="consumer_id">Consumer ID</label>
                <input type="text" id="consumer_id" name="consumer_id" placeholder="Enter consumer ID to generate bill" required>
              </div>
              
              <div class="button-group">
                <button type="button" class="back-btn" onclick="location.href='/'">Back to Dashboard</button>
                <button type="submit" class="submit-btn">Generate Bill</button>
              </div>
            </form>
          </div>
        </div>
      </body>
      </html>
    HTML
  end

  def handle_add_consumer(req, res)
    begin
      @db.add_consumer({
        name: req.query['name'],
        consumer_id: req.query['consumer_id'],
        address: req.query['address'],
        consumer_type: req.query['consumer_type'],
        billing_type: req.query['billing_type'] || 'postpaid',
        meter_no: req.query['meter_no']
      })
      res.content_type = 'text/html'
      res.body = success_page("Consumer '#{req.query['name']}' added successfully with #{req.query['billing_type'] || 'postpaid'} billing!")
    rescue => e
      res.content_type = 'text/html'
      res.body = error_page("Failed to add consumer: #{e.message}")
    end
  end
  
  def handle_prepaid_recharge(req, res)
    begin
      consumer_id = req.query['consumer_id']
      amount = req.query['recharge_amount'].to_f
      
      # Check if consumer exists and is prepaid
      consumer = @db.find_consumer_by_id(consumer_id)
      raise ArgumentError, "Consumer not found" unless consumer
      raise ArgumentError, "Consumer is not on prepaid billing" unless consumer['billing_type'] == 'prepaid'
      
      # Add balance
      @db.add_prepaid_balance(consumer_id, amount)
      new_balance = @db.get_prepaid_balance(consumer_id)
      
      res.content_type = 'text/html'
      res.body = success_page("Recharge successful! ₹#{amount} added. New balance: ₹#{new_balance}")
    rescue => e
      res.content_type = 'text/html'
      res.body = error_page("Failed to recharge: #{e.message}")
    end
  end
  
  def handle_payment_confirmation(req, res)
    begin
      consumer_id = req.query['consumer_id']
      amount = req.query['recharge_amount'].to_f
      
      # Validate consumer exists and is prepaid
      consumer = @db.find_consumer_by_id(consumer_id)
      raise ArgumentError, "Consumer not found" unless consumer
      raise ArgumentError, "Consumer is not on prepaid billing" unless consumer['billing_type'] == 'prepaid'
      
      # Simulate payment processing delay
      sleep(1)
      
      # Add balance after successful payment
      @db.add_prepaid_balance(consumer_id, amount)
      new_balance = @db.get_prepaid_balance(consumer_id)
      
      res.content_type = 'text/html'
      res.body = payment_success_page(consumer_id, amount, new_balance)
    rescue => e
      res.content_type = 'text/html'
      res.body = error_page("Payment failed: #{e.message}")
    end
  end

  def handle_meter_reading(req, res)
    begin
      units = @meter.add_reading(
        req.query['consumer_id'],
        req.query['previous_reading'].to_i,
        req.query['current_reading'].to_i
      )
      res.content_type = 'text/html'
      res.body = success_page("Meter reading recorded! Units consumed: #{units}")
    rescue => e
      res.content_type = 'text/html'
      res.body = error_page("Failed to record reading: #{e.message}")
    end
  end

  def handle_generate_bill(req, res)
    begin
      bill = @meter.generate_bill(req.query['consumer_id'])
      res.content_type = 'text/html'
      res.body = bill_display(bill)
    rescue => e
      res.content_type = 'text/html'
      res.body = error_page("Failed to generate bill: #{e.message}")
    end
  end

  def payment_success_page(consumer_id, amount, new_balance)
    <<~HTML
      <!DOCTYPE html>
      <html>
      <head>
        <title>Payment Success - Smart EB</title>
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <style>
          * { margin: 0; padding: 0; box-sizing: border-box; }
          
          body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: linear-gradient(135deg, #27ae60 0%, #2ecc71 100%);
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 20px;
          }
          
          .container {
            max-width: 500px;
            background: white;
            border-radius: 20px;
            padding: 40px;
            text-align: center;
            box-shadow: 0 20px 40px rgba(0,0,0,0.1);
            animation: bounceIn 0.6s ease-out;
          }
          
          .success-animation {
            width: 100px;
            height: 100px;
            margin: 0 auto 20px;
            background: #27ae60;
            border-radius: 50%;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 3rem;
            color: white;
            animation: pulse 2s infinite;
          }
          
          h2 {
            color: #2c3e50;
            font-size: 2rem;
            margin-bottom: 20px;
          }
          
          .payment-details {
            background: #f8f9fa;
            border-radius: 15px;
            padding: 25px;
            margin: 25px 0;
          }
          
          .detail-row {
            display: flex;
            justify-content: space-between;
            margin-bottom: 10px;
            padding: 5px 0;
          }
          
          .detail-row.highlight {
            font-weight: bold;
            font-size: 1.2rem;
            color: #27ae60;
            border-top: 2px solid #e9ecef;
            padding-top: 15px;
            margin-top: 15px;
          }
          
          .transaction-id {
            background: #e3f2fd;
            border-radius: 10px;
            padding: 15px;
            margin: 20px 0;
            font-family: monospace;
            font-size: 1.1rem;
            color: #1976d2;
          }
          
          button {
            background: linear-gradient(45deg, #3498db, #2980b9);
            color: white;
            padding: 15px 30px;
            border: none;
            border-radius: 25px;
            font-size: 1rem;
            font-weight: 600;
            cursor: pointer;
            transition: all 0.3s ease;
            margin: 10px;
          }
          
          button:hover {
            transform: translateY(-2px);
            box-shadow: 0 8px 25px rgba(52, 152, 219, 0.3);
          }
          
          .receipt-btn {
            background: linear-gradient(45deg, #8e44ad, #9b59b6);
          }
          
          @keyframes bounceIn {
            0% { opacity: 0; transform: scale(0.3); }
            50% { opacity: 1; transform: scale(1.05); }
            70% { transform: scale(0.9); }
            100% { opacity: 1; transform: scale(1); }
          }
          
          @keyframes pulse {
            0% { transform: scale(1); }
            50% { transform: scale(1.1); }
            100% { transform: scale(1); }
          }
        </style>
      </head>
      <body>
        <div class="container">
          <div class="success-animation">✓</div>
          <h2>Payment Successful!</h2>
          <p>Your prepaid recharge has been completed successfully.</p>
          
          <div class="payment-details">
            <div class="detail-row">
              <span>Consumer ID:</span>
              <span>#{consumer_id}</span>
            </div>
            <div class="detail-row">
              <span>Recharge Amount:</span>
              <span>₹#{amount}</span>
            </div>
            <div class="detail-row">
              <span>Payment Method:</span>
              <span>UPI</span>
            </div>
            <div class="detail-row">
              <span>Status:</span>
              <span style="color: #27ae60;">SUCCESS</span>
            </div>
            <div class="detail-row highlight">
              <span>New Balance:</span>
              <span>₹#{new_balance}</span>
            </div>
          </div>
          
          <div class="transaction-id">
            <strong>Transaction ID:</strong> TXN#{Time.now.strftime('%Y%m%d%H%M%S')}#{rand(1000..9999)}
          </div>
          
          <button onclick="window.print()" class="receipt-btn">Print Receipt</button>
          <button onclick="location.href='/'">Back to Dashboard</button>
        </div>
      </body>
      </html>
    HTML
  end

  def success_page(message)
    <<~HTML
      <!DOCTYPE html>
      <html>
      <head>
        <title>Success - Smart EB</title>
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <style>
          * { margin: 0; padding: 0; box-sizing: border-box; }
          
          body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: linear-gradient(135deg, #27ae60 0%, #2ecc71 100%);
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 20px;
          }
          
          .container {
            max-width: 500px;
            background: white;
            border-radius: 20px;
            padding: 40px;
            text-align: center;
            box-shadow: 0 20px 40px rgba(0,0,0,0.1);
            animation: bounceIn 0.6s ease-out;
          }
          
          .success-icon {
            font-size: 4rem;
            color: #27ae60;
            margin-bottom: 20px;
            animation: pulse 2s infinite;
          }
          
          h2 {
            color: #2c3e50;
            font-size: 2rem;
            margin-bottom: 20px;
          }
          
          .success-message {
            color: #27ae60;
            font-size: 1.2rem;
            margin: 20px 0 30px;
            line-height: 1.5;
          }
          
          button {
            background: linear-gradient(45deg, #3498db, #2980b9);
            color: white;
            padding: 15px 30px;
            border: none;
            border-radius: 25px;
            font-size: 1rem;
            font-weight: 600;
            cursor: pointer;
            transition: all 0.3s ease;
          }
          
          button:hover {
            transform: translateY(-2px);
            box-shadow: 0 8px 25px rgba(52, 152, 219, 0.3);
          }
          
          @keyframes bounceIn {
            0% { opacity: 0; transform: scale(0.3); }
            50% { opacity: 1; transform: scale(1.05); }
            70% { transform: scale(0.9); }
            100% { opacity: 1; transform: scale(1); }
          }
          
          @keyframes pulse {
            0% { transform: scale(1); }
            50% { transform: scale(1.1); }
            100% { transform: scale(1); }
          }
        </style>
      </head>
      <body>
        <div class="container">
          <div class="success-icon">✓</div>
          <h2>Success!</h2>
          <div class="success-message">#{message}</div>
          <button onclick="location.href='/'">Back to Dashboard</button>
        </div>
      </body>
      </html>
    HTML
  end

  def error_page(message)
    <<~HTML
      <!DOCTYPE html>
      <html>
      <head>
        <title>Error - Smart EB</title>
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <style>
          * { margin: 0; padding: 0; box-sizing: border-box; }
          
          body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: linear-gradient(135deg, #e74c3c 0%, #c0392b 100%);
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 20px;
          }
          
          .container {
            max-width: 500px;
            background: white;
            border-radius: 20px;
            padding: 40px;
            text-align: center;
            box-shadow: 0 20px 40px rgba(0,0,0,0.1);
            animation: shake 0.6s ease-out;
          }
          
          .error-icon {
            font-size: 4rem;
            color: #e74c3c;
            margin-bottom: 20px;
          }
          
          h2 {
            color: #2c3e50;
            font-size: 2rem;
            margin-bottom: 20px;
          }
          
          .error-message {
            color: #e74c3c;
            font-size: 1.2rem;
            margin: 20px 0 30px;
            line-height: 1.5;
          }
          
          button {
            background: linear-gradient(45deg, #3498db, #2980b9);
            color: white;
            padding: 15px 30px;
            border: none;
            border-radius: 25px;
            font-size: 1rem;
            font-weight: 600;
            cursor: pointer;
            transition: all 0.3s ease;
          }
          
          button:hover {
            transform: translateY(-2px);
            box-shadow: 0 8px 25px rgba(52, 152, 219, 0.3);
          }
          
          @keyframes shake {
            0%, 100% { transform: translateX(0); }
            10%, 30%, 50%, 70%, 90% { transform: translateX(-5px); }
            20%, 40%, 60%, 80% { transform: translateX(5px); }
          }
        </style>
      </head>
      <body>
        <div class="container">
          <div class="error-icon">⚠️</div>
          <h2>Oops! Something went wrong</h2>
          <div class="error-message">#{message}</div>
          <button onclick="location.href='/'">Back to Dashboard</button>
        </div>
      </body>
      </html>
    HTML
  end

  def bill_display(bill)
    breakdown_html = bill[:breakdown].map do |slab|
      "<tr><td>#{slab[:range]} units</td><td class='text-center'>#{slab[:units]}</td><td class='text-right'>₹#{slab[:rate]}</td><td class='text-right amount'>₹#{slab[:charge]}</td></tr>"
    end.join

    <<~HTML
      <!DOCTYPE html>
      <html>
      <head>
        <title>Electricity Bill - Smart EB</title>
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <style>
          * { margin: 0; padding: 0; box-sizing: border-box; }
          
          body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: #f8f9fa;
            padding: 20px;
            color: #2c3e50;
          }
          
          .bill-container {
            max-width: 800px;
            margin: 0 auto;
            background: white;
            border-radius: 15px;
            box-shadow: 0 10px 30px rgba(0,0,0,0.1);
            overflow: hidden;
            animation: slideIn 0.5s ease-out;
          }
          
          .bill-header {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            padding: 30px;
            text-align: center;
            position: relative;
          }
          
          .bill-header::before {
            content: '';
            position: absolute;
            top: 0;
            left: 0;
            right: 0;
            bottom: 0;
            background: url('data:image/svg+xml,<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"><circle cx="50" cy="50" r="2" fill="%23ffffff" opacity="0.1"/></svg>') repeat;
          }
          
          .company-logo {
            font-size: 3rem;
            margin-bottom: 10px;
          }
          
          .company-name {
            font-size: 2rem;
            font-weight: bold;
            margin-bottom: 5px;
          }
          
          .bill-title {
            font-size: 1.2rem;
            opacity: 0.9;
          }
          
          .bill-content {
            padding: 40px;
          }
          
          .bill-info {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 30px;
            margin-bottom: 30px;
          }
          
          .info-section h3 {
            color: #667eea;
            font-size: 1.1rem;
            margin-bottom: 15px;
            border-bottom: 2px solid #667eea;
            padding-bottom: 5px;
          }
          
          .info-item {
            display: flex;
            justify-content: space-between;
            margin-bottom: 8px;
            padding: 5px 0;
          }
          
          .info-label {
            font-weight: 600;
            color: #7f8c8d;
          }
          
          .info-value {
            font-weight: bold;
            color: #2c3e50;
          }
          
          .consumption-summary {
            background: linear-gradient(135deg, #f8f9fa 0%, #e9ecef 100%);
            border-radius: 10px;
            padding: 20px;
            margin: 30px 0;
            text-align: center;
          }
          
          .consumption-summary h3 {
            color: #495057;
            margin-bottom: 15px;
          }
          
          .consumption-grid {
            display: grid;
            grid-template-columns: repeat(3, 1fr);
            gap: 20px;
          }
          
          .consumption-item {
            text-align: center;
          }
          
          .consumption-value {
            font-size: 1.5rem;
            font-weight: bold;
            color: #667eea;
          }
          
          .consumption-label {
            font-size: 0.9rem;
            color: #6c757d;
            margin-top: 5px;
          }
          
          .charges-section {
            margin: 30px 0;
          }
          
          .charges-section h3 {
            color: #495057;
            margin-bottom: 20px;
            font-size: 1.3rem;
          }
          
          .charges-table {
            width: 100%;
            border-collapse: collapse;
            border-radius: 10px;
            overflow: hidden;
            box-shadow: 0 0 20px rgba(0,0,0,0.05);
          }
          
          .charges-table th {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            padding: 15px;
            font-weight: 600;
            text-align: left;
          }
          
          .charges-table td {
            padding: 12px 15px;
            border-bottom: 1px solid #e9ecef;
          }
          
          .charges-table tr:nth-child(even) {
            background: #f8f9fa;
          }
          
          .charges-table tr:hover {
            background: #e3f2fd;
          }
          
          .text-center { text-align: center; }
          .text-right { text-align: right; }
          
          .amount {
            font-weight: bold;
            color: #27ae60;
          }
          
          .bill-summary {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            border-radius: 15px;
            padding: 25px;
            margin: 30px 0;
          }
          
          .summary-row {
            display: flex;
            justify-content: space-between;
            margin-bottom: 10px;
            padding: 5px 0;
          }
          
          .summary-row.total {
            border-top: 2px solid rgba(255,255,255,0.3);
            margin-top: 15px;
            padding-top: 15px;
            font-size: 1.3rem;
            font-weight: bold;
          }
          
          .action-buttons {
            text-align: center;
            margin-top: 30px;
          }
          
          .btn {
            display: inline-block;
            padding: 12px 25px;
            margin: 0 10px;
            border: none;
            border-radius: 25px;
            font-weight: 600;
            text-decoration: none;
            cursor: pointer;
            transition: all 0.3s ease;
          }
          
          .btn-primary {
            background: linear-gradient(45deg, #3498db, #2980b9);
            color: white;
          }
          
          .btn-secondary {
            background: #95a5a6;
            color: white;
          }
          
          .btn:hover {
            transform: translateY(-2px);
            box-shadow: 0 8px 25px rgba(0,0,0,0.2);
          }
          
          @keyframes slideIn {
            from {
              opacity: 0;
              transform: translateY(30px);
            }
            to {
              opacity: 1;
              transform: translateY(0);
            }
          }
          
          @media (max-width: 768px) {
            .bill-info {
              grid-template-columns: 1fr;
              gap: 20px;
            }
            
            .consumption-grid {
              grid-template-columns: 1fr;
            }
            
            .charges-table {
              font-size: 0.9rem;
            }
          }
        </style>
      </head>
      <body>
        <div class="bill-container">
          <div class="bill-header">
            <div class="company-logo">⚡</div>
            <div class="company-name">Smart EB Management</div>
            <div class="bill-title">Electricity Bill Invoice</div>
          </div>
          
          <div class="bill-content">
            <div class="bill-info">
              <div class="info-section">
                <h3>Consumer Information</h3>
                <div class="info-item">
                  <span class="info-label">Consumer ID:</span>
                  <span class="info-value">#{bill[:consumer_id]}</span>
                </div>
                <div class="info-item">
                  <span class="info-label">Name:</span>
                  <span class="info-value">#{bill[:consumer_name]}</span>
                </div>
                <div class="info-item">
                  <span class="info-label">Type:</span>
                  <span class="info-value">#{bill[:consumer_type].capitalize}</span>
                </div>
                <div class="info-item">
                  <span class="info-label">Billing Type:</span>
                  <span class="info-value">#{bill[:billing_type].capitalize}</span>
                </div>
                <div class="info-item">
                  <span class="info-label">Meter No:</span>
                  <span class="info-value">#{bill[:meter_no]}</span>
                </div>
                #{bill[:billing_type] == 'prepaid' ? "<div class='info-item'><span class='info-label'>Prepaid Balance:</span><span class='info-value'>₹#{bill[:prepaid_balance]}</span></div>" : ''}
              </div>
              
              <div class="info-section">
                <h3>Bill Information</h3>
                <div class="info-item">
                  <span class="info-label">Bill Date:</span>
                  <span class="info-value">#{bill[:bill_date]}</span>
                </div>
                <div class="info-item">
                  <span class="info-label">Billing Period:</span>
                  <span class="info-value">Monthly</span>
                </div>
                <div class="info-item">
                  <span class="info-label">Due Date:</span>
                  <span class="info-value">#{Date.parse(bill[:bill_date]) + 30}</span>
                </div>
              </div>
            </div>
            
            <div class="consumption-summary">
              <h3>Consumption Summary</h3>
              <div class="consumption-grid">
                <div class="consumption-item">
                  <div class="consumption-value">#{bill[:previous_reading]}</div>
                  <div class="consumption-label">Previous Reading</div>
                </div>
                <div class="consumption-item">
                  <div class="consumption-value">#{bill[:current_reading]}</div>
                  <div class="consumption-label">Current Reading</div>
                </div>
                <div class="consumption-item">
                  <div class="consumption-value">#{bill[:units]}</div>
                  <div class="consumption-label">Units Consumed</div>
                </div>
              </div>
            </div>
            
            <div class="charges-section">
              <h3>Charges Breakdown</h3>
              <table class="charges-table">
                <thead>
                  <tr>
                    <th>Slab Range</th>
                    <th class="text-center">Units</th>
                    <th class="text-right">Rate (₹/unit)</th>
                    <th class="text-right">Amount (₹)</th>
                  </tr>
                </thead>
                <tbody>
                  #{breakdown_html}
                </tbody>
              </table>
            </div>
            
            <div class="bill-summary">
              <div class="summary-row">
                <span>Energy Charges:</span>
                <span>₹#{bill[:energy_charge]}</span>
              </div>
              <div class="summary-row">
                <span>Fixed Charges:</span>
                <span>₹#{bill[:fixed_charge]}</span>
              </div>
              <div class="summary-row total">
                <span>TOTAL AMOUNT:</span>
                <span>₹#{bill[:total]}</span>
              </div>
              #{bill[:billing_type] == 'prepaid' ? "<div class='summary-row'><span>Payment Status:</span><span>#{bill[:bill_status] == 'paid' ? 'PAID (Prepaid)' : bill[:bill_status] == 'insufficient_balance' ? 'INSUFFICIENT BALANCE' : 'PENDING'}</span></div>" : ''}
            </div>
            
            <div class="action-buttons">
              <button class="btn btn-secondary" onclick="window.print()">Print Bill</button>
              <button class="btn btn-primary" onclick="location.href='/'">Back to Dashboard</button>
            </div>
          </div>
        </div>
      </body>
      </html>
    HTML
  end

  def start
    puts "Smart EB Management Web Server starting on http://localhost:3000"
    puts "Press Ctrl+C to stop the server"
    
    trap 'INT' do
      @server.shutdown
    end
    
    @server.start
  end
end

if __FILE__ == $0
  server = SmartEBWebServer.new
  server.start
end