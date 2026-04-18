require "csv"

task import_points: :environment do
  # Require user email as parameter
  user_email = ENV["USER_EMAIL"]

  if user_email.blank?
    puts "ERROR: USER_EMAIL is required!"
    puts "Usage: USER_EMAIL=user@example.com bin/rails import_points"
    exit 1
  end

  # Find the user
  user = User.find_by(email: user_email)
  unless user
    puts "ERROR: User with email '#{user_email}' not found!"
    puts "Please make sure the user exists in the system."
    exit 1
  end

  puts "Importing points for user: #{user.email}"

  url = "https://eu.kobotoolbox.org/api/v2/assets/aWq6EPAbXJhoH659qnUpi5/export-settings/esoFmGa5NwADvcKpAM3Lhd6/data.csv"
  path = "tmp/points.csv"

  unless File.exist?(path)
    puts "Downloading CSV from KoBo Toolbox..."
    response = HTTP.follow.get(url)
    File.binwrite(path, response.body.to_s)
    puts "CSV downloaded to #{path}"
  end

  created_count = 0
  skipped_count = 0
  error_count = 0

  puts "Starting import..."

  CSV.foreach(path, headers: true, encoding: "utf-8", col_sep: ";") do |row|
    # Extract data from CSV
    title = row["nome"]&.strip
    description = row["descricao"]&.strip
    latitude = row["_Escolhe um local_latitude"]&.to_f
    longitude = row["_Escolhe um local_longitude"]&.to_f
    photo_url = row["Point and shoot! Use the camera to take a photo_URL"]&.strip
    portfolio_name = row["pelouro"]&.strip
    theme_name = row["tema - DEP"]&.strip
    uuid = row["_uuid"]&.strip

    # Skip if essential data is missing
    if title.blank? || description.blank? || latitude.nil? || longitude.nil?
      puts "Skipping row with missing essential data: UUID #{uuid}"
      skipped_count += 1
      next
    end

    # Skip if point already exists (based on UUID or coordinates + title)
    existing_point = Point.find_by(
      title: title,
      latitude: latitude.round(6),
      longitude: longitude.round(6)
    )

    if existing_point
      puts "Point already exists: #{title}"
      skipped_count += 1
      next
    end

    # Find or create theme
    theme = nil
    if theme_name.present?
      theme = Theme.find_by(name: theme_name)
      unless theme
        theme = Theme.create!(
          name: theme_name,
          description: "Auto-imported from KoBo",
          active: true,
          color: "##{SecureRandom.hex(3)}" # Random color
        )
        puts "Created new theme: #{theme_name}"
      end
    end

    # Find or create portfolio
    portfolio = nil
    if portfolio_name.present?
      portfolio = Portfolio.find_by(name: portfolio_name)

      unless portfolio
        portfolio = Portfolio.create!(
          name: portfolio_name,
          description: "Auto-imported from KoBo",
          active: true,
          color: "##{SecureRandom.hex(3)}" # Random color
        )
        puts "Created new portfolio: #{portfolio_name}"
      end
    end

    # Skip if we couldn't find or create theme/portfolio
    unless theme && portfolio
      puts "Skipping row - missing theme or portfolio: #{title}"
      skipped_count += 1
      next
    end

    # Create point
    point = Point.create!(
      title: title,
      description: description,
      latitude: latitude,
      longitude: longitude,
      user: user,
      theme: theme,
      portfolio: portfolio
    )

    # Download and attach photo if URL is present
    if photo_url.present? && photo_url.start_with?("http")
      begin
        puts "Downloading photo for: #{title}"
        response = HTTP.follow.get(photo_url)

        if response.status.success?
          # Extract filename from URL or create one
          filename = File.basename(URI.parse(photo_url).path)
          filename = "photo_#{point.id}.jpg" if filename.blank? || !filename.include?(".")

          point.photos.attach(
            io: StringIO.new(response.body.to_s),
            filename: filename,
            content_type: response.content_type || "image/jpeg"
          )
          puts "Photo attached for: #{title}"
        else
          puts "Failed to download photo for: #{title} (HTTP #{response.status})"
        end
      rescue => e
        puts "Error downloading photo for #{title}: #{e.message}"
      end
    end

    puts "Created point: #{title}"
    created_count += 1
  rescue => e
    puts "Error creating point from row: #{e.message}"
    puts "Row data: #{row.to_h}"
    error_count += 1
  end

  puts "\n=== Import Summary ==="
  puts "Created: #{created_count} points"
  puts "Skipped: #{skipped_count} points"
  puts "Errors: #{error_count} points"
  puts "========================"
end
