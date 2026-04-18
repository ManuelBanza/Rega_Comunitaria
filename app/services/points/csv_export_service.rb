require "csv"

module Points
  class CsvExportService
    def self.export(points = nil)
      new(points).export
    end

    def initialize(points = nil)
      @points = points || Point.all
    end

    def export
      CSV.generate(headers: true) do |csv|
        csv << headers

        @points.each do |point|
          csv << row_data(point)
        end
      end
    end

    private

    def headers
      [
        "ID",
        "Title",
        "Description",
        "Address",
        "Geometry Type",
        "Latitude",
        "Longitude",
        "Polygon Coordinates",
        "Theme",
        "Portfolio",
        "User",
        "Status",
        "Created At",
        "Updated At",
        "Photo Count",
        "Before Photos",
        "After Photos"
      ]
    end

    def row_data(point)
      [
        point.slug,
        point.title,
        point.description,
        point.address,
        point.geometry_type,
        point.latitude,
        point.longitude,
        point.geometry_coordinates&.to_json,
        point.theme_display,
        point.portfolio_display,
        point.user.email,
        point.resolved_status,
        point.created_at&.strftime("%Y-%m-%d %H:%M:%S"),
        point.updated_at&.strftime("%Y-%m-%d %H:%M:%S"),
        point.photo_count,
        before_photo_urls(point),
        after_photo_urls(point)
      ]
    end

    def before_photo_urls(point)
      photo_urls_by_context(point, "before").join("; ")
    end

    def after_photo_urls(point)
      photo_urls_by_context(point, "after").join("; ")
    end

    def photo_urls_by_context(point, context)
      return [] unless point.photos.attached?

      point.photos_sorted.map do |photo|
        photo_context = point.get_photo_context(photo)
        (photo_context == context) ? generate_photo_url(photo) : nil
      end.compact
    end

    def generate_photo_url(photo)
      Rails.application.routes.url_helpers.rails_blob_url(
        photo,
        only_path: false,
        host: default_host
      )
    rescue => e
      Rails.logger.warn("Failed to generate photo URL: #{e.message}")
      ""
    end

    def default_host
      if Rails.env.test?
        "test.example.com"
      else
        Rails.application.config.action_controller.default_url_options[:host] ||
          ActionMailer::Base.default_url_options[:host] ||
          "example.com"
      end
    end
  end
end
