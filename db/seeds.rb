# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

# Create themes and portfolios (needed for all environments)
puts "Creating portfolios and themes..." # standard:disable Rails/Output

# Create default portfolios first
default_portfolios = [
  {name: "DAU", description: "Divisão de Ambiente Urbano", color: "#10B981"},
  {name: "DEP", description: "Divisão de Espaço Público", color: "#F59E0B"},
  {name: "DIS", description: "Divisão de Intervenção Social", color: "#8B5CF6"}
]

portfolios = {}
default_portfolios.each do |portfolio_data|
  portfolio = Portfolio.find_or_create_by!(name: portfolio_data[:name]) do |p|
    p.description = portfolio_data[:description]
    p.color = portfolio_data[:color]
    p.active = true
  end
  portfolios[portfolio.name] = portfolio
  puts "Created portfolio: #{portfolio.name}"  # standard:disable Rails/Output
end

# Create themes with portfolio assignments
default_themes = [
  {name: "Lixo para recolher", description: "...", color: "#DC2626", portfolio: "DAU"},
  {name: "Esplanada medidas irregulares", description: "...", color: "#16A34A", portfolio: "DAU"},
  {name: "Estacionamento Abusivo", description: "...", color: "#EA580C", portfolio: "DEP"},
  {name: "Acessibilidade Pedonal", description: "...", color: "#2563EB", portfolio: "DEP"},
  {name: "Pilarete danificado", description: "...", color: "#7C3AED", portfolio: "DEP"},
  {name: "Mobiliário urbano danificado", description: "...", color: "#C2410C", portfolio: "DEP"},
  {name: "Caldeira vazia", description: "...", color: "#059669", portfolio: "DEP"},
  {name: "Caldeira com cepo", description: "...", color: "#0D9488", portfolio: "DEP"},
  {name: "Deservagem em áreas verdes", description: "...", color: "#65A30D", portfolio: "DEP"},
  {name: "Bebedouro entupido/avariado", description: "...", color: "#0891B2", portfolio: "DEP"},
  {name: "Consumo drogas", description: "...", color: "#BE123C", portfolio: "DIS"},
  {name: "Pessoas em situação de sem abrigo (Solicitar ajuda)", description: "...", color: "#7C2D12", portfolio: "DIS"}
]

default_themes.each do |theme_data|
  portfolio = portfolios[theme_data[:portfolio]]
  theme = Theme.find_or_create_by!(name: theme_data[:name]) do |t|
    t.description = theme_data[:description]
    t.color = theme_data[:color]
    t.active = true
    t.portfolio = portfolio
  end
  puts "Created theme: #{theme.name} (Portfolio: #{theme.portfolio.name})"  # standard:disable Rails/Output
end

# Create sample users for development
if Rails.env.development?
  puts "Creating sample users for development..."  # standard:disable Rails/Output

  # Create an admin user
  admin = User.find_or_create_by!(email: "admin@mepa.app") do |user|
    user.password = "password123"
    user.password_confirmation = "password123"
    user.admin = true
  end
  puts "Created admin user: #{admin.email}"  # standard:disable Rails/Output

  # Create some regular users
  users_data = [
    {email: "alice@example.com", password: "password123", admin: false},
    {email: "bob@example.com", password: "password123", admin: true},
    {email: "charlie@example.com", password: "password123", admin: false}
  ]

  users_data.each do |user_data|
    user = User.find_or_create_by!(email: user_data[:email]) do |u|
      u.password = user_data[:password]
      u.password_confirmation = user_data[:password]
      u.admin = user_data[:admin]
    end
    puts "Created user: #{user.email}"  # standard:disable Rails/Output
  end

  # Create a demo invited user (we'll skip the actual invitation for seed data)
  demo_user = User.find_or_create_by!(email: "demo@example.com") do |user|
    user.password = "password123"
    user.password_confirmation = "password123"
  end
  puts "Created demo user: #{demo_user.email}"  # standard:disable Rails/Output

  # Create sample points of interest
  puts "Creating sample points of interest..."  # standard:disable Rails/Output

  sample_points = [
    {
      title: "Estacionamento em Passeio",
      description: "Veículo estacionado irregularmente em passeio, impedindo a circulação de peões.",
      theme: "Estacionamento Abusivo",
      portfolio: "DEP",
      user: admin,
      latitude: 38.736946,
      longitude: -9.142685
    },
    {
      title: "Rampa de Acesso Bloqueada",
      description: "Rampa de acesso para pessoas com mobilidade reduzida obstruída por obstáculos.",
      theme: "Acessibilidade Pedonal",
      portfolio: "DEP",
      user: User.find_by(email: "alice@example.com"),
      latitude: 38.708663,
      longitude: -9.136556
    },
    {
      title: "Estacionamento em Lugar Reservado",
      description: "Veículo sem dístico estacionado em lugar reservado a pessoas com deficiência.",
      theme: "Estacionamento Abusivo",
      portfolio: "DEP",
      user: User.find_by(email: "bob@example.com"),
      latitude: 38.722252,
      longitude: -9.139337
    },
    {
      title: "Passeio com Barreiras",
      description: "Passeio com obstáculos que dificultam a circulação de pessoas com mobilidade reduzida.",
      theme: "Acessibilidade Pedonal",
      portfolio: "DEP",
      user: admin,
      latitude: 38.744125,
      longitude: -9.158843
    },
    {
      title: "Estacionamento em Passadeira",
      description: "Veículo estacionado sobre passadeira, criando perigo para peões.",
      theme: "Estacionamento Abusivo",
      portfolio: "DEP",
      user: User.find_by(email: "charlie@example.com"),
      latitude: 38.714722,
      longitude: -9.135000
    },
    {
      title: "Semáforo Sonoro Avariado",
      description: "Semáforo sem sinal sonoro para pessoas com deficiência visual.",
      theme: "Acessibilidade Pedonal",
      portfolio: "DEP",
      user: demo_user,
      latitude: 38.729837,
      longitude: -9.150370
    }
  ]

  sample_points.each do |point_data|
    theme = Theme.find_by(name: point_data[:theme])
    portfolio = Portfolio.find_by(name: point_data[:portfolio])

    point = Point.find_or_create_by!(
      title: point_data[:title],
      user: point_data[:user]
    ) do |p|
      p.description = point_data[:description]
      p.theme = theme
      p.portfolio = portfolio
      p.latitude = point_data[:latitude]
      p.longitude = point_data[:longitude]
    end
    puts "Created point: #{point.title}"  # standard:disable Rails/Output
  end

  puts "✅ Seed data created successfully!"  # standard:disable Rails/Output
  puts "📧 You can sign in with:"  # standard:disable Rails/Output
  puts "   admin@mepa.app / password123"  # standard:disable Rails/Output
  puts "   alice@example.com / password123"  # standard:disable Rails/Output
  puts "   bob@example.com / password123"  # standard:disable Rails/Output
  puts "   charlie@example.com / password123"  # standard:disable Rails/Output
  puts "   demo@example.com / password123"  # standard:disable Rails/Output
  puts ""  # standard:disable Rails/Output
  puts "📍 Created #{Point.count} points of interest"  # standard:disable Rails/Output
  puts "🎨 Created #{Theme.count} themes"  # standard:disable Rails/Output
  puts "📂 Created #{Portfolio.count} portfolios"  # standard:disable Rails/Output
end
